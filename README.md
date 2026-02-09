# WordPress Stack with Docker Compose

A complete WordPress development stack with MariaDB database, FileBrowser for file management, and Adminer for database administration.

## 📦 What's Included

This Docker Compose stack includes four services:

### 1. **WordPress** (`wordpress:latest`)
- The main WordPress CMS application
- Connected to MariaDB database
- Persistent file storage via Docker volume
- Health checks to ensure service availability

### 2. **MariaDB** (`mariadb:11`)
- MySQL-compatible database server
- Dedicated WordPress database
- Persistent data storage
- Automatic health monitoring

### 3. **FileBrowser** (`filebrowser/filebrowser:latest`) 🔑
- Web-based file manager for WordPress files
- Direct access to WordPress installation files
- Allows editing, uploading, and managing files through a web interface
- Persistent configuration and database storage

### 4. **Adminer** (`adminer:latest`)
- Lightweight database management interface
- Dark theme enabled (pepa-linha-dark)
- Pre-configured to connect to MariaDB
- Alternative to phpMyAdmin

## 🚀 Quick Start

### Prerequisites
- Docker and Docker Compose installed
- Environment variables configured (see below)

### Required Environment Variables

Create a `.env` file in the same directory as `docker-compose.yaml`:

```env
# WordPress Database Credentials
SERVICE_USER_WORDPRESS=wordpress_user
SERVICE_PASSWORD_WORDPRESS=your_secure_password

# MariaDB Root Password
SERVICE_PASSWORD_ROOT=your_root_password

# Optional: Service URLs (if using a reverse proxy)
SERVICE_URL_WORDPRESS=http://localhost:8080
SERVICE_FQDN_FILEBROWSER=http://localhost:8081
SERVICE_FQDN_ADMINER=http://localhost:8082
```

### Start the Stack

```bash
docker-compose up -d
```

### Access the Services

- **WordPress**: `http://localhost` (or your configured SERVICE_URL_WORDPRESS)
- **FileBrowser**: `http://localhost` (or your configured SERVICE_FQDN_FILEBROWSER)
- **Adminer**: `http://localhost` (or your configured SERVICE_FQDN_ADMINER)

## 🔐 Getting FileBrowser Credentials

**IMPORTANT**: FileBrowser creates default credentials on first startup. You **MUST** retrieve these from the container logs.

### Method 1: View Logs During First Start

When you first start the stack, watch the FileBrowser logs:

```bash
docker-compose logs filebrowser
```

Look for output similar to:

```
filebrowser_1  | 2024/01/01 12:00:00 Using database: /database/filebrowser.db
filebrowser_1  | 2024/01/01 12:00:00 Creating new database
filebrowser_1  | 2024/01/01 12:00:00 Username: admin
filebrowser_1  | 2024/01/01 12:00:00 Password: admin
```

### Method 2: Check Logs After Startup

If you missed the initial logs:

```bash
docker-compose logs filebrowser | grep -i "username\|password"
```

### Method 3: View Live Logs

To see logs in real-time:

```bash
docker-compose logs -f filebrowser
```

Press `Ctrl+C` to exit.

### Default Credentials

If no custom configuration exists, FileBrowser typically uses:

- **Username**: `admin`
- **Password**: `admin`

⚠️ **Security Warning**: Change the default password immediately after first login!

### Changing FileBrowser Password

1. Log in to FileBrowser with the default credentials
2. Click on **Settings** (gear icon) in the top right
3. Go to **User Management**
4. Click on the `admin` user
5. Update the password
6. Save changes

## 📊 Adminer Database Access

To access your WordPress database through Adminer:

1. Open Adminer in your browser
2. Use these credentials:
   - **System**: MySQL
   - **Server**: `mariadb`
   - **Username**: Value from `SERVICE_USER_WORDPRESS`
   - **Password**: Value from `SERVICE_PASSWORD_WORDPRESS`
   - **Database**: `wordpress`

## 🗂️ Docker Volumes

The stack creates four persistent volumes:

- `wordpress-files`: WordPress installation files (accessible via FileBrowser)
- `mariadb-data`: Database files
- `filebrowser-config`: FileBrowser configuration
- `filebrowser-database`: FileBrowser user database

## 🔧 Management Commands

### View All Logs
```bash
docker-compose logs
```

### View Specific Service Logs
```bash
docker-compose logs wordpress
docker-compose logs mariadb
docker-compose logs filebrowser
docker-compose logs adminer
```

### Restart Services
```bash
docker-compose restart
```

### Stop Services
```bash
docker-compose stop
```

### Remove Services (keeps volumes)
```bash
docker-compose down
```

### Remove Services and Volumes (⚠️ destroys data)
```bash
docker-compose down -v
```

### Check Service Status
```bash
docker-compose ps
```

## 🛡️ Security Best Practices

1. **Change Default Passwords**: Always change FileBrowser's default `admin/admin` credentials
2. **Use Strong Passwords**: Set complex passwords in your `.env` file
3. **Secure Environment Variables**: Never commit `.env` file to version control
4. **Restrict Access**: Use firewall rules or reverse proxy authentication
5. **Regular Updates**: Keep Docker images updated with `docker-compose pull`
6. **Backup Regularly**: Backup the volumes, especially `wordpress-files` and `mariadb-data`

## 🔄 Updating Services

To update all services to their latest versions:

```bash
docker-compose pull
docker-compose up -d
```

## 🐛 Troubleshooting

### FileBrowser Won't Start
Check logs: `docker-compose logs filebrowser`

### Can't Connect to Database
1. Verify MariaDB is running: `docker-compose ps mariadb`
2. Check MariaDB logs: `docker-compose logs mariadb`
3. Verify environment variables are set correctly

### WordPress Installation Loop
Clear browser cache and cookies, then try again.

### Lost FileBrowser Password
Reset by removing the FileBrowser database volume:
```bash
docker-compose down
docker volume rm wordpress-stack-docker_filebrowser-database
docker-compose up -d
```
Check logs for new credentials.

## 📝 Notes

- This stack is designed for development/staging environments
- For production use, consider adding SSL/TLS, additional security measures, and backup solutions
- FileBrowser provides direct access to WordPress files - use with caution
- The MariaDB root password should be kept secure and not shared

## 📄 License

This configuration is provided as-is for use with open-source software components. Each service maintains its own license:
- WordPress: GPLv2 or later
- MariaDB: GPLv2
- FileBrowser: Apache License 2.0
- Adminer: Apache License 2.0 or GPL 2

## 🤝 Contributing

Feel free to submit issues or pull requests to improve this stack configuration.
