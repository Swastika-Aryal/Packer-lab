#!/bin/bash
set -euxo pipefail

apt-get update
apt-get install -y nginx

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

systemctl enable nginx
systemctl restart nginx

nginx -v
systemctl is-active nginx
curl http://localhost