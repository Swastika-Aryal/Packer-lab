
#!/bin/bash

set -Eeuo pipefail

# Get hostname supplied by Terraform
DOMAIN="${1:?Usage: generate-certs.sh <website-hostname>}"

# Configure local hostname resolution inside the VM
if ! grep -qE "^[[:space:]]*127\.0\.0\.1[[:space:]]+.*${DOMAIN}([[:space:]]|$)" /etc/hosts; then
    echo "127.0.0.1 ${DOMAIN}" >> /etc/hosts
fi

# Configuration paths
CA_DIR="/etc/ssl/packer-lab/ca"
SSL_DIR="/etc/nginx/ssl"
NGINX_CONFIG="/etc/nginx/sites-available/packer-site"
NGINX_ENABLED="/etc/nginx/sites-enabled/packer-site"

echo "Starting HTTPS configuration for ${DOMAIN}"

# Validate hostname configuration exists
if [[ ! -f "$NGINX_CONFIG" ]]; then
    echo "ERROR: Nginx configuration not found: $NGINX_CONFIG"
    exit 1
fi

# Install OpenSSL if missing
if ! command -v openssl >/dev/null 2>&1; then
    apt-get update
    apt-get install -y openssl
fi

# Create certificate directories
install -d -o root -g root -m 700 "$CA_DIR"
install -d -o root -g root -m 755 "$SSL_DIR"

# Generate private CA key
openssl genrsa \
    -out "$CA_DIR/ca.key" 4096

# Generate CA certificate
openssl req -x509 -new -nodes \
    -key "$CA_DIR/ca.key" \
    -sha256 \
    -days 3650 \
    -out "$CA_DIR/ca.crt" \
    -subj "/C=NP/ST=Bagmati/L=Kathmandu/O=Packer-Lab/OU=DevOps/CN=Packer-Lab-Root-CA" \
    -addext "basicConstraints=critical,CA:TRUE" \
    -addext "keyUsage=critical,keyCertSign,cRLSign"

# Generate server private key
openssl genrsa \
    -out "$SSL_DIR/server.key" 2048

# Generate server certificate request
openssl req -new \
    -key "$SSL_DIR/server.key" \
    -out /tmp/server.csr \
    -subj "/C=NP/ST=Bagmati/L=Kathmandu/O=Packer-Lab/OU=DevOps/CN=${DOMAIN}"

# Define server certificate extensions
cat > /tmp/server.ext <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:${DOMAIN}
EOF

# Sign server certificate using private CA
openssl x509 -req \
    -in /tmp/server.csr \
    -CA "$CA_DIR/ca.crt" \
    -CAkey "$CA_DIR/ca.key" \
    -CAcreateserial \
    -out "$SSL_DIR/server.crt" \
    -days 365 \
    -sha256 \
    -extfile /tmp/server.ext

# Set secure file permissions
chmod 700 "$CA_DIR"
chmod 600 "$CA_DIR/ca.key"
chmod 644 "$CA_DIR/ca.crt"
chmod 600 "$SSL_DIR/server.key"
chmod 644 "$SSL_DIR/server.crt"

# Verify certificate against our CA
openssl verify \
    -CAfile "$CA_DIR/ca.crt" \
    "$SSL_DIR/server.crt"

# Verify the certificate hostname
openssl x509 \
    -in "$SSL_DIR/server.crt" \
    -noout \
    -checkhost "$DOMAIN"

# Remove temporary certificate files
rm -f /tmp/server.csr /tmp/server.ext

# Replace hostname placeholder in Nginx configuration
sed -i "s|\${DOMAIN}|${DOMAIN}|g" "$NGINX_CONFIG"

# Enable the custom Nginx site
ln -sfn "$NGINX_CONFIG" "$NGINX_ENABLED"

# Remove default site if present
rm -f /etc/nginx/sites-enabled/default

# Validate Nginx configuration
nginx -t

# Enable Nginx at boot
systemctl enable nginx

# Start or restart Nginx
systemctl restart nginx

# Verify Nginx is running
systemctl is-active --quiet nginx

echo "----------------------------------------"
echo "HTTPS configuration completed successfully"
echo "Hostname: ${DOMAIN}"
echo "Certificate: $SSL_DIR/server.crt"
echo "Nginx status: Active"
echo "----------------------------------------"
