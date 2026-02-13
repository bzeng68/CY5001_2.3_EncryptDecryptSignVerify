#!/bin/bash

# file to describe usage of the script if the user provides wrong arguments
usage() {
    echo "Usage:"
    echo "Encrypt: ./zeng.br.sh -e <receiver_public_key_file> <plaintext_file> <encrypted_file> <encrypted_key_file>"
    echo "Decrypt: ./zeng.br.sh -d <receiver_private_key_file> <encrypted_file> <encrypted_key_file> <decrypted_file>"
}

# get encrypt or decrypt flag
while getopts "ed" opt; do
    case $opt in
        e)
            mode="encrypt"
            ;;
        d)
            mode="decrypt"
            ;;
        *)
            usage
            exit 1
            ;;
    esac
done

# shift parameters to get the other arguments
shift $((OPTIND -1))

if [ "$mode" == "encrypt" ]; then
    receiver_pub="$1"
    plaintext_file="$2"
    encrypted_file="$3"
    encrypted_key_file="$4"

    # generate rand session key
    random_key=$(openssl rand -hex 24)

    # generate random iv
    random_iv=$(openssl rand -hex 16)
    
    # encrypt plaintext with session key
    openssl aes-192-ctr \
        -iter 1000000 \
        -nosalt \
        -K "$random_key" \
        -iv "$random_iv" \
        -e -in "$plaintext_file" -out temp_encrypted.bin
    
    # prepend iv to encrypted file (16 bytes in hex = 32 chars)
    echo -n "$random_iv" > "$encrypted_file"
    cat temp_encrypted.bin >> "$encrypted_file"

    # encrypt session key with receiver's public key
    echo -n "$random_key" > random_key
    openssl pkeyutl -encrypt -inkey "$receiver_pub" -pubin -in random_key -out "$encrypted_key_file"

    # cleanup random key
    rm random_key temp_encrypted.bin
elif [ "$mode" == "decrypt" ]; then
    receiver_priv="$1"
    encrypted_file="$2"
    encrypted_key="$3"
    output_dec_file="$4"

    # decrypt encrypted session key with receiver's private key
    openssl pkeyutl -decrypt -inkey "$receiver_priv" -in "$encrypted_key" -out decrypted_key

    # extract iv from head of encrypted file (16 bytes in hex = 32 chars)
    extracted_iv=$(head -c 32 "$encrypted_file")
    
    # extract encrypted data (skip first 32 bytes)
    tail -c +33 "$encrypted_file" > temp_encrypted_data.bin
    
    # decrypt file with decrypted session key and extracted iv
    openssl aes-192-ctr \
        -iter 1000000 \
        -nosalt \
        -K "$(cat decrypted_key)" \
        -iv "$extracted_iv" \
        -d -in temp_encrypted_data.bin -out "$output_dec_file"

    # cleanup
    rm decrypted_key temp_encrypted_data.bin
else
    usage
    exit 1
fi