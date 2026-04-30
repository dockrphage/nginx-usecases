Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/focal64"
  config.vm.network "private_network", ip: "192.168.56.10"
  
  # Create local directories if they don't exist
  Dir.mkdir("./nginx-config") unless File.exist?("./nginx-config")
  Dir.mkdir("./www") unless File.exist?("./www")
  Dir.mkdir("./www/site1") unless File.exist?("./www/site1")
  Dir.mkdir("./www/site2") unless File.exist?("./www/site2")
  Dir.mkdir("./www/site3") unless File.exist?("./www/site3")
  
  # Sync folders
  config.vm.synced_folder "./nginx-config", "/etc/nginx/conf.d", type: "rsync",
    rsync__exclude: [".vagrant/", ".git/", "*.swp", "*.tmp", ".DS_Store"]
  config.vm.synced_folder "./www", "/var/www", type: "rsync",
    rsync__exclude: [".vagrant/", ".git/", "*.swp", "*.tmp", ".DS_Store"]
  
  config.vm.provider "virtualbox" do |vb|
    vb.memory = "512"
    vb.cpus = 1
    vb.name = "nginx-devops-lab"
  end
  
  # Provisioning script - fixed to handle default site properly
  config.vm.provision "shell", inline: <<-SHELL
    set -e
    
    echo "=== Installing NGINX ==="
    export DEBIAN_FRONTEND=noninteractive
    apt-get update
    
    # Install NGINX but don't start it yet
    apt-get install -y -q nginx apache2-utils curl wget
    
    echo "=== Removing default NGINX site BEFORE starting NGINX ==="
    # Remove the default site files that cause conflicts
    rm -f /etc/nginx/sites-enabled/default
    rm -f /etc/nginx/sites-available/default
    rm -f /etc/nginx/conf.d/default.conf
    
    # Create a minimal safe default config
    cat > /etc/nginx/conf.d/00-default.conf << 'NGINXCONF'
server {
    listen 80 default_server;
    server_name _;
    root /var/www/site1;
    index index.html;
    
    location / {
        try_files $uri $uri/ =404;
    }
}
NGINXCONF
    
    echo "=== Creating sample content ==="
    mkdir -p /var/www/site1 /var/www/site2 /var/www/site3
    mkdir -p /var/www/backend{1,2,3}
    
    # Create sample index pages if they don't exist in synced folder
    if [ ! -f /var/www/site1/index.html ]; then
      cat > /var/www/site1/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Site 1 - DevOps Lab</title></head>
<body>
<h1>Site 1 - Basic Static Site</h1>
<p>NGINX is working correctly in your Vagrant VM!</p>
<p>Server IP: 192.168.56.10</p>
</body>
</html>
HTML
    fi
    
    if [ ! -f /var/www/site2/index.html ]; then
      cat > /var/www/site2/index.html << 'HTML'
<!DOCTYPE html>
<html>
<head><title>Site 2 - Virtual Host</title></head>
<body>
<h1>Site 2 - Another Virtual Host</h1>
<p>This demonstrates multiple domains on one NGINX instance.</p>
</body>
</html>
HTML
    fi
    
    # Create backend test files
    echo "Backend Server 1 - Response from port 5001" > /var/www/backend1/index.html
    echo "Backend Server 2 - Response from port 5002" > /var/www/backend2/index.html
    echo "Backend Server 3 - Response from port 5003" > /var/www/backend3/index.html
    
    echo "=== Creating SSL certificates ==="
    mkdir -p /etc/ssl/private
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
      -keyout /etc/ssl/private/selfsigned.key \
      -out /etc/ssl/certs/selfsigned.crt \
      -subj "/CN=secure.demo" 2>/dev/null
    chmod 600 /etc/ssl/private/selfsigned.key
    
    echo "=== Testing and starting NGINX ==="
    # Test configuration
    nginx -t
    
    # Start NGINX
    systemctl enable nginx
    systemctl start nginx
    
    # Verify it's running
    if systemctl is-active --quiet nginx; then
      echo "✅ NGINX started successfully"
    else
      echo "❌ NGINX failed to start"
      systemctl status nginx --no-pager
      exit 1
    fi
    
    echo "========================================="
    echo "✅ Vagrant VM is ready!"
    echo "📝 Test commands:"
    echo "   curl -H 'Host: site1.local' http://192.168.56.10"
    echo "   curl -H 'Host: site2.local' http://192.168.56.10"
    echo "========================================="
  SHELL
end
