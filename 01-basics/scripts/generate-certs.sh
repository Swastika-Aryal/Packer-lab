
#!/bin/bash

set -euo pipefail

# Get hostname from Terraform
DOMAIN="${1:?Hostname is required}"

# Install OpenSSL
apt-get update
apt-get install -y openssl

# Create certificate directories
mkdir -p /etc/ssl/packer-lab/ca
mkdir -p /etc/nginx/ssl

# Generate private CA key
openssl genrsa \
  -out /etc/ssl/packer-lab/ca/ca.key 4096

# Generate CA certificate
openssl req -x509 -new -nodes \
  -key /etc/ssl/packer-lab/ca/ca.key \
  -sha256 \
  -days 3650 \
  -out /etc/ssl/packer-lab/ca/ca.crt \
  -subj "/C=NP/ST=Bagmati/L=Kathmandu/O=Packer-Lab/OU=DevOps/CN=Packer-Lab-Root-CA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"

# Generate server private key
openssl genrsa \
  -out /etc/nginx/ssl/server.key 2048

# Generate server CSR using the supplied hostname
openssl req -new \
  -key /etc/nginx/ssl/server.key \
  -out /tmp/server.csr \
  -subj "/C=NP/ST=Bagmati/L=Kathmandu/O=Packer-Lab/OU=DevOps/CN=${DOMAIN}"

# Create server certificate extensions
cat > /tmp/server.ext <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature,keyEncipherment
extendedKeyUsage=serverAuth
subjectAltName=DNS:${DOMAIN}
EOF

# Sign server certificate using our CA
openssl x509 -req \
  -in /tmp/server.csr \
  -CA /etc/ssl/packer-lab/ca/ca.crt \
  -CAkey /etc/ssl/packer-lab/ca/ca.key \
  -CAcreateserial \
  -out /etc/nginx/ssl/server.crt \
  -days 365 \
  -sha256 \
  -extfile /tmp/server.ext

# Set permissions
chmod 700 /etc/ssl/packer-lab/ca
chmod 600 /etc/ssl/packer-lab/ca/ca.key
chmod 644 /etc/ssl/packer-lab/ca/ca.crt
chmod 600 /etc/nginx/ssl/server.key
chmod 644 /etc/nginx/ssl/server.crt

# Verify generated certificate
openssl verify \
  -CAfile /etc/ssl/packer-lab/ca/ca.crt \
  /etc/nginx/ssl/server.crt

# Clean temporary files
rm -f /tmp/server.csr /tmp/server.ext

# Replace hostname placeholder in Nginx configuration
sed -i "s|\${DOMAIN}|${DOMAIN}|g" \
  /etc/nginx/sites-available/swastika

# Enable the Nginx TLS site
ln -sfn /etc/nginx/sites-available/swastika \
  /etc/nginx/sites-enabled/swastika

# Validate Nginx configuration
nginx -t

# Enable Nginx at boot
systemctl enable nginx

# Start or restart Nginx
systemctl restart nginx

# Verify Nginx is running
systemctl is-active nginx

echo "Certificates successfully generated for ${DOMAIN}"

