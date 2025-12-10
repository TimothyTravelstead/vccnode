# VCCNode System Setup Documentation

## Architecture Overview

```
                    ┌─────────────────────────────────────┐
                    │            NGINX                     │
                    │         (Port 80/443)                │
                    └───────────────┬─────────────────────┘
                                    │
                    ┌───────────────┴───────────────┐
                    │                               │
              *.php requests              All other requests
                    │                               │
                    ▼                               ▼
        ┌───────────────────┐           ┌───────────────────┐
        │     PHP-FPM       │           │      Node.js      │
        │   (Unix Socket)   │           │    (Port 3000)    │
        └───────────────────┘           └───────────────────┘
```

## Server Details

- **OS**: Ubuntu (Linux 6.8.0)
- **Web Server**: Nginx 1.24.0
- **Node.js Runtime**: Managed by PM2
- **PHP Version**: 8.3.6
- **SSL**: Let's Encrypt (Certbot)

## Directory Structure

```
/var/www/vccnode/
├── index.html          # Served by Node.js (Hello World)
├── info.php            # Served by PHP-FPM (Hello World)
├── server.js           # Node.js Express server
├── package.json        # Node.js dependencies
├── node_modules/       # Installed packages
└── .env                # Environment variables
```

## Configuration Files

### Nginx Site Configuration
**Location**: `/etc/nginx/sites-available/vccnode.org`

- Routes `*.php` files to PHP-FPM via Unix socket
- Proxies all other requests to Node.js on port 3000
- SSL configured via Certbot (Let's Encrypt)
- HTTP (port 80) redirects to HTTPS (port 443)

### PHP-FPM Configuration
**Location**: `/etc/php/8.3/fpm/pool.d/www.conf`

- Socket: `/run/php/php8.3-fpm.sock`
- User/Group: `www-data`
- Process Manager: dynamic

## Service Management

### Node.js (PM2)

```bash
# View status
pm2 status

# Restart the app
pm2 restart vccnode

# View logs
pm2 logs vccnode

# Stop the app
pm2 stop vccnode

# Start the app
pm2 start vccnode
```

### Nginx

```bash
# Test configuration
sudo nginx -t

# Reload configuration
sudo systemctl reload nginx

# Restart nginx
sudo systemctl restart nginx

# View status
sudo systemctl status nginx
```

### PHP-FPM

```bash
# Restart PHP-FPM
sudo systemctl restart php8.3-fpm

# View status
sudo systemctl status php8.3-fpm
```

## Adding New Files

### PHP Files
1. Create `.php` file in `/var/www/vccnode/`
2. Ensure readable permissions: `chmod 644 filename.php`
3. Access at `https://vccnode.org/filename.php`

### Static Files (via Node.js)
1. Add files to `/var/www/vccnode/`
2. Express serves static files from the root directory
3. Access at `https://vccnode.org/filename`

### Node.js Routes
1. Edit `/var/www/vccnode/server.js`
2. Add new routes using Express
3. Restart: `pm2 restart vccnode`

## SSL Certificates

Managed by Certbot (Let's Encrypt):
- Certificate: `/etc/letsencrypt/live/vccnode.org/fullchain.pem`
- Private Key: `/etc/letsencrypt/live/vccnode.org/privkey.pem`

Renewal is automatic via Certbot timer. To manually renew:
```bash
sudo certbot renew
```

## Troubleshooting

### Check service status
```bash
pm2 status                        # Node.js
sudo systemctl status nginx       # Nginx
sudo systemctl status php8.3-fpm  # PHP-FPM
```

### View logs
```bash
pm2 logs vccnode                           # Node.js app logs
sudo tail -f /var/log/nginx/error.log      # Nginx errors
sudo tail -f /var/log/nginx/access.log     # Nginx access
sudo tail -f /var/log/php8.3-fpm.log       # PHP-FPM logs
```

### Common issues

| Issue | Solution |
|-------|----------|
| PHP "Access denied" | Check file permissions: `chmod 644 file.php` |
| 502 Bad Gateway | Restart PHP-FPM or Node.js |
| Node.js not responding | `pm2 restart vccnode` |
| Config changes not applied | `sudo nginx -t && sudo systemctl reload nginx` |

## Installed PHP Extensions

- php-fpm
- php-mysql
- php-curl
- php-xml
- php-mbstring
