
#!/bin/bash
set -euxo pipefail

# Update package lists
apt-get update

# Install Nginx
apt-get install -y nginx

# Create a simple HTML page
cat > /var/www/html/index.html <<'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Hello</title>
</head>
<body>
    <h1>Hello World!</h1>
    <p>My custom webpage created using Packer.</p>
</body>
</html>
EOF

# Enable and start Nginx
systemctl enable nginx
systemctl restart nginx

# Verify Nginx installation
nginx -v

# Verify Nginx is running
systemctl is-active nginx

# Verify the HTML page
curl http://localhost
