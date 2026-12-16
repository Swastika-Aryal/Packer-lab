
#!/bin/bash
set -euxo pipefail

# Install Nginx and OpenSSL
apt-get update
apt-get install -y nginx openssl

# Create website
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Packer TLS Lab</title>
</head>
<body>
    <h1>Hello World!</h1>
    <p>Website hosted using a custom Packer Azure image.</p>
    <p>HTTPS enabled with Nginx.</p>
</body>
</html>
EOF

nginx -v
