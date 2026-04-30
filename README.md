Nanoguide #55

Objective is to try handson different usecases of nginx.


## Step 1: We start with a Minimal Base Vagrant VM

```bash
# Create a new clean directory
mkdir ~/nginx-lab && cd ~/nginx-lab

# Create a minimal Vagrantfile
cat > Vagrantfile << 'EOF'
Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/focal64"
  config.vm.network "private_network", ip: "192.168.56.10"
  
  config.vm.provider "virtualbox" do |vb|
    vb.memory = "512"
    vb.cpus = 1
  end
end
EOF

# Start the VM
vagrant up

# SSH into the VM
vagrant ssh
```

## Step 2: Inside VM - Install and Setup Basic NGINX

Now you're inside the VM. Let's install NGINX manually:

```bash
# Update package list
sudo apt update

# Install NGINX
sudo apt install -y nginx

# Check NGINX status
sudo systemctl status nginx

# Test default page
curl localhost

# Find your VM's IP address
ip addr show | grep inet
```

Check in browser (http://192.168.56.10/)
You should see the default NGINX welcome page.

## Step 3: Create Your First Static Website

```bash
# Create a directory for your site
sudo mkdir -p /var/www/mysite

# Create an index.html file
sudo tee /var/www/mysite/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>My First NGINX Site</title>
</head>
<body>
    <h1>Hello from NGINX!</h1>
    <p>This is my first static website.</p>
    <p>Server IP: 192.168.56.10</p>
</body>
</html>
EOF

# Create a new NGINX configuration
sudo tee /etc/nginx/sites-available/mysite << 'EOF'
server {
    listen 80;
    server_name mysite.local;
    
    root /var/www/mysite;
    index index.html;
    
    location / {
        try_files $uri $uri/ =404;
    }
}
EOF

# Enable the site
sudo ln -s /etc/nginx/sites-available/mysite /etc/nginx/sites-enabled/

# Remove default site
sudo rm /etc/nginx/sites-enabled/default

# Test configuration
sudo nginx -t

# Reload NGINX
sudo systemctl reload nginx
```

Now on your **host machine** (open a new terminal), test it:

```bash
curl -H "Host: mysite.local" http://192.168.56.10
```

## Step 4: Add a Second Virtual Host

Inside the VM:

```bash
# Create second site directory
sudo mkdir -p /var/www/secondsite

# Create its index page
sudo tee /var/www/secondsite/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>Second Virtual Host</title>
</head>
<body>
    <h1>Welcome to Site 2!</h1>
    <p>This demonstrates virtual hosting with NGINX.</p>
</body>
</html>
EOF

# Create config for second site
sudo tee /etc/nginx/sites-available/secondsite << 'EOF'
server {
    listen 80;
    server_name secondsite.local;
    
    root /var/www/secondsite;
    index index.html;
}
EOF

# Enable the site
sudo ln -s /etc/nginx/sites-available/secondsite /etc/nginx/sites-enabled/

# Test and reload
sudo nginx -t
sudo systemctl reload nginx
```

Test from your host:

```bash
curl -H "Host: mysite.local" http://192.168.56.10
curl -H "Host: secondsite.local" http://192.168.56.10
```

Right now, your browser doesn’t know that:

- `mysite.local` → `192.168.56.10`
- `secondsite.local` → `192.168.56.10`

`curl -H "Host: ..."` works because you manually inject the Host header.  
Browsers don’t do that — they rely on DNS or `/etc/hosts`.

---

## ✅ Add entries to your host machine’s `/etc/hosts` & try the sites in browser

### On Linux or macOS (host machine):


```
sudo tee -a /etc/hosts <<EOF
192.168.56.10   mysite.local
192.168.56.10   secondsite.local
EOF
```

### On Windows:

Append the same lines to C:\Windows\System32\drivers\etc\hosts


---

## ✅ Now you can open:

```
http://mysite.local
http://secondsite.local
```

Your browser will send the correct Host header automatically.
---

**🎯 Learning Point:** NGINX uses `server_name` to route requests to different websites on the same server.

## Step 5: Set Up a Reverse Proxy

Inside the VM, let's create a simple backend app:

```bash
# Install Python for a simple HTTP server
sudo apt install -y python3

# Create a backend directory
mkdir -p ~/backend
echo "Response from backend server on port 5000" > ~/backend/index.html

# Start a simple HTTP server on port 5000
cd ~/backend
python3 -m http.server 5000 &

# Verify it's running
curl http://localhost:5000
```

Now configure NGINX as a reverse proxy:

```bash
# Create reverse proxy config
sudo tee /etc/nginx/sites-available/reverseproxy << 'EOF'
server {
    listen 80;
    server_name proxy.demo;
    
    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
EOF

# Enable the config
sudo ln -s /etc/nginx/sites-available/reverseproxy /etc/nginx/sites-enabled/

# Test and reload
sudo nginx -t
sudo systemctl reload nginx
```

Test from your host:

```bash
curl -H "Host: proxy.demo" http://192.168.56.10
```
## ✅ Add entries to your host machine’s `/etc/hosts` & try the sites in browser
```
sudo tee -a /etc/hosts <<EOF
192.168.56.10 proxy.demo
EOF
```



**🎯 Learning Point:** NGINX forwards requests to backend services. The client never knows about the backend.

## Step 6: Load Balancing - Multiple Backends

Inside the VM, let's create three backend servers:

```bash
# Create three backend directories
mkdir -p ~/backend{1,2,3}

# Create different responses to view LB in action
echo "Response from BACKEND 1 (port 5001)" > ~/backend1/index.html
echo "Response from BACKEND 2 (port 5002)" > ~/backend2/index.html
echo "Response from BACKEND 3 (port 5003)" > ~/backend3/index.html

# Start three servers on different ports
cd ~/backend1 && python3 -m http.server 5001 &
cd ~/backend2 && python3 -m http.server 5002 &
cd ~/backend3 && python3 -m http.server 5003 &

# Verify they're running
curl http://localhost:5001
curl http://localhost:5002
curl http://localhost:5003
```

Now configure NGINX for load balancing:

```bash
sudo tee /etc/nginx/sites-available/loadbalancer << 'EOF'
upstream backend_group {
    server 127.0.0.1:5001;
    server 127.0.0.1:5002;
    server 127.0.0.1:5003;
}

server {
    listen 80;
    server_name lb.demo;
    
    location / {
        proxy_pass http://backend_group;
        proxy_set_header Host $host;
        add_header X-Backend $upstream_addr always;
    }
}
EOF

# Enable and reload
sudo ln -s /etc/nginx/sites-available/loadbalancer /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

From your host - 
notice the responses rotate & also test in browser:

```bash
sudo tee -a /etc/hosts <<EOF
192.168.56.10 lb.demo
EOF
# Run multiple times to see round-robin
curl -H "Host: lb.demo" http://192.168.56.10
curl -H "Host: lb.demo" http://192.168.56.10
curl -H "Host: lb.demo" http://192.168.56.10
```

**🎯 Learning Point:** The `upstream` block distributes traffic across multiple backends. Default is round-robin.

## Step 7: Add SSL/TLS (Self-Signed Certificate)

Inside the VM:

```bash
# Generate a self-signed certificate
sudo mkdir -p /etc/nginx/ssl
sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/nginx/ssl/selfsigned.key \
  -out /etc/nginx/ssl/selfsigned.crt \
  -subj "/CN=secure.local"

# Create SSL config
sudo tee /etc/nginx/sites-available/ssl-site << 'EOF'
server {
    listen 443 ssl;
    server_name secure.local;
    
    ssl_certificate /etc/nginx/ssl/selfsigned.crt;
    ssl_certificate_key /etc/nginx/ssl/selfsigned.key;
    
    root /var/www/mysite;
    index index.html;
}

server {
    listen 80;
    server_name secure.local;
    return 301 https://$server_name$request_uri;
}
EOF

# Enable and reload
sudo ln -s /etc/nginx/sites-available/ssl-site /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

Test from your host (ignore certificate warning):

```bash
# Test HTTPS
curl -k https://192.168.56.10 -H "Host: secure.local"

# Test HTTP to HTTPS redirect
curl -I http://192.168.56.10 -H "Host: secure.local"
```

**🎯 Learning Point:** SSL termination happens at NGINX. It handles encryption and forwards plain HTTP to backends.

## Step 8: Add Rate Limiting

Inside the VM:

## **1. Define the rate‑limit zone (must be inside `http{}`)**  
Edit `/etc/nginx/nginx.conf`:

```nginx
http {
    limit_req_zone $binary_remote_addr zone=login:10m rate=5r/s;

    include /etc/nginx/sites-enabled/*;
}
```

### Why this matters  
- `limit_req_zone` **only works** in the `http{}` context.  
- If placed in a server block file, NGINX parses it but **does not activate it**.

---

## **2. Create the rate‑limited endpoint (server block)**  
`/etc/nginx/sites-available/ratelimit`:

```
sudo tee /etc/nginx/sites-available/ratelimit<<'EOF'
server {
    listen 80;
    server_name ratelimit.demo;

    root /var/www/mysite;
    index index.html;

    location /login {
        limit_req zone=login burst=3 nodelay;
        limit_req_status 429;

        add_header Content-Type text/plain;
        try_files /login.txt =200;
    }

    location / {
        try_files $uri $uri/ =404;
    }
}
EOF
```

### Why `try_files` is required  
- `return` executes **before** the rate‑limit phase → rate limiting never triggers.  
- `try_files` executes **after** the rate‑limit phase → rate limiting works.

---

## **3. Create the mock login response file**

```bash
sudo mkdir -p /var/www/mysite
echo "Login endpoint - you're rate limited!" | sudo tee /var/www/mysite/login.txt
```

---

## **4. Enable the site**

```bash
sudo ln -s /etc/nginx/sites-available/ratelimit /etc/nginx/sites-enabled/
```

---

## **5. Validate and reload**

```bash
sudo nginx -t
sudo systemctl reload nginx
```

---

## **6. Test the rate limit**

```bash
for i in {1..10}; do
  echo -n "Request $i: "
  curl -s -o /dev/null -w "%{http_code}\n" http://ratelimit.demo/login
done
```

### Expected output

```
200
200
200
200
200
429
429
429
429
429
```

---

# **Why this setup works**

### ✔️ Rate limit zone is active  
Defined in `http{}` → NGINX registers it.

### ✔️ `/login` location is matched  
Both `/login` and `/login/` hit the same block.

### ✔️ Rate limiting phase executes  
Because `try_files` does not short‑circuit the request.

### ✔️ Burst + rate behave predictably  
- `rate=5r/s` → 5 requests per second  
- `burst=3` → 3 extra allowed  
- Total allowed before 429 = 8  
- Your test sends 10 → last 2 get 429



**🎯 Learning Point:** Rate limiting protects APIs from brute force attacks or DDoS.

## Step 9: Check Logs and Debug

Inside the VM:

```bash
# Check access logs
sudo tail -f /var/log/nginx/access.log

# In another terminal (from host), make some requests
curl -H "Host: mysite.local" http://192.168.56.10

# Check error logs
sudo tail -f /var/log/nginx/error.log

# Enable debug mode for a site
sudo tee /etc/nginx/sites-available/mysite << 'EOF'
server {
    listen 80;
    server_name mysite.local;
    
    root /var/www/mysite;
    index index.html;
    
    # Enable debug logging
    error_log /var/log/nginx/mysite.error.log debug;
    
    location / {
        try_files $uri $uri/ =404;
    }
}
EOF

sudo nginx -t && sudo systemctl reload nginx
```

**🎯 Learning Point:** Logs are your best friend for debugging. Different log levels (info, warn, error, debug) give different detail levels.

## Quick Reference - Commands to Remember

```bash
# Configuration management
sudo nginx -t              # Test configuration syntax
sudo systemctl reload nginx # Reload without dropping connections
sudo systemctl restart nginx # Full restart
sudo systemctl status nginx  # Check status

# Check what's running
sudo netstat -tulpn | grep nginx  # See what ports NGINX is listening on
ps aux | grep nginx                # See NGINX processes

# Log locations
/var/log/nginx/access.log   # All requests
/var/log/nginx/error.log    # Errors and debug info

# Configuration locations
/etc/nginx/nginx.conf       # Main config
/etc/nginx/sites-available/ # Available sites (config files)
/etc/nginx/sites-enabled/   # Enabled sites (symlinks)
```

## Practice Exercises for Interview Prep

1. **Add a 4th backend** to the load balancer group
2. **Change load balancing algorithm** to `least_conn` or `ip_hash`
3. **Add custom error page** for 404 errors
4. **Implement IP whitelisting** for the `/admin` endpoint
5. **Add caching** to the reverse proxy

