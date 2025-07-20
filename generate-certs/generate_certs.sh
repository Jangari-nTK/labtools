#!/bin/bash

# Stop on error
set -e

# --- Configuration ---
if [ "$#" -eq 0 ]; then
    echo "Usage: $0 <SAN1> <SAN2> ..."
    echo "Example: $0 DNS:localhost IP:127.0.0.1 DNS:mydomain.com"
    exit 1
fi

# --- Directory and File Paths ---
CERT_DIR="certs-$(date +%Y%m%d%H%M%S)"
CA_KEY="$CERT_DIR/ca.key"
CA_CERT="$CERT_DIR/ca.crt"
SERVER_KEY="$CERT_DIR/server.key"
SERVER_CSR="$CERT_DIR/server.csr"
SERVER_CERT="$CERT_DIR/server.crt"

# Create certs directory if it doesn't exist
mkdir -p $CERT_DIR

# --- Embedded OpenSSL CA Configuration ---
CA_OPENSSL_CONF=$(cat << EOF
[ req ]
distinguished_name = req_distinguished_name
x509_extensions = v3_ca
prompt = no

[ req_distinguished_name ]
C = JP
ST = Tokyo
L = Chiyoda
O = My CA
CN = My Root CA

[ v3_ca ]
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer
basicConstraints = critical,CA:true
keyUsage = critical, digitalSignature, cRLSign, keyCertSign
EOF
)

# --- Generate CA Certificate ---
# Since the output directory is always new, we don't need to check if the CA exists.
echo "Generating CA private key..."
openssl genrsa -out $CA_KEY 2048
echo "Generating CA certificate..."
openssl req -new -x509 -days 3650 -key $CA_KEY -out $CA_CERT -config <(echo "$CA_OPENSSL_CONF")
echo "CA certificate generated: $CA_CERT"

# --- Generate Server Certificate ---
echo "Generating server private key..."
openssl genrsa -out $SERVER_KEY 2048

# --- Create dynamic OpenSSL config for server cert ---
TMP_CONF=$(mktemp)

# Find the first DNS entry for the Common Name, otherwise use the first argument.
COMMON_NAME=""
for san in "$@"; do
    if [[ $san == DNS:* ]]; then
        COMMON_NAME="${san#DNS:}"
        break
    fi
done

if [ -z "$COMMON_NAME" ]; then
    if [[ $1 == *:* ]]; then
        COMMON_NAME="${1#*:}"
    else
        COMMON_NAME=$1
    fi
fi

# Create the temporary config file from scratch
cat << EOF > $TMP_CONF
[ req ]
distinguished_name = server_req_distinguished_name
prompt = no

[ server_req_distinguished_name ]
C = JP
ST = Tokyo
L = Chiyoda
O = My Server
CN = $COMMON_NAME

[ v3_server ]
basicConstraints = CA:FALSE
nsCertType = server
nsComment = "OpenSSL Generated Server Certificate"
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid,issuer:always
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[ alt_names ]
EOF

# Add SANs from arguments
dns_count=1
ip_count=1
for san in "$@"; do
    if [[ $san == DNS:* ]]; then
        echo "DNS.$dns_count = ${san#DNS:}" >> $TMP_CONF
        ((dns_count++))
    elif [[ $san == IP:* ]]; then
        echo "IP.$ip_count = ${san#IP:}" >> $TMP_CONF
        ((ip_count++))
    fi
done

# --- Generate CSR and Sign ---
echo "Generating server certificate signing request (CSR)..."
openssl req -new -key $SERVER_KEY -out $SERVER_CSR -config $TMP_CONF

echo "Signing server certificate with CA..."
openssl x509 -req -days 365 -in $SERVER_CSR -CA $CA_CERT -CAkey $CA_KEY -CAcreateserial -out $SERVER_CERT \
  -extfile $TMP_CONF -extensions v3_server

echo "Server certificate generated: $SERVER_CERT"

echo "Cleaning up..."
rm $SERVER_CSR
rm $TMP_CONF

echo "Done."
