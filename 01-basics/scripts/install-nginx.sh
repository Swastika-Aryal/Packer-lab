
#!/bin/bash

set -Eeuo pipefail

echo "Starting Nginx installation..."

# Update package repositories
apt-get update

# Install Nginx and OpenSSL
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx openssl

# Create website directory
mkdir -p /var/www/html

# Create website
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Packer TLS Lab</title>
</head>
<body>
    <h1>Hello World!</h1>
    <p>Website hosted using a custom Packer Azure image.</p>
    <p>HTTPS enabled with Nginx.</p>
</body>
</html>
EOF

# Verify Nginx installation
nginx -v

# Verify OpenSSL installation
openssl version

# Verify website file
test -s /var/www/html/index.html

echo "Nginx installation and website creation completed successfully."
