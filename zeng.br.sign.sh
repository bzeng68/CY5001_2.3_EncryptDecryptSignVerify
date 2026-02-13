#!/bin/bash

# file to describe usage of the script if the user provides wrong arguments
usage() {
    echo "Usage:"
    echo "Sign: ./zeng.br.sign.sh -s <private_key> <file_to_sign> <signature_output>"
    echo "Verify: ./zeng.br.sign.sh -v <public_key> <file_to_verify> <signature_file>"
}

# get sign or validate flag
while getopts "sv" opt; do
    case $opt in
        s)
            mode="sign"
            ;;
        v)
            mode="verify"
            ;;
        *)
            usage
            exit 1
            ;;
    esac
done

# shift parameters to get the other arguments
shift $((OPTIND -1))

if [ "$mode" == "sign" ]; then
    priv_key="$1"
    file_to_sign="$2"
    signature_output="$3"

    # sign the file
    openssl dgst -sha256 -sign "$priv_key" -out "$signature_output" "$file_to_sign"
elif [ "$mode" == "verify" ]; then
    pub_key="$1"
    file_to_verify="$2"
    signature_file="$3"

    # verify signature
    openssl dgst -sha256 -verify "$pub_key" -signature "$signature_file" "$file_to_verify"
else
    usage
    exit 1
fi