# WordPress Stack for Coolify (Docker Compose)

A complete WordPress stack for **Coolify** with MariaDB database, FileBrowser for file management, and Adminer for database administration. This stack is meant to be deployed and managed via **Coolify**—do not run `docker-compose` directly; use Coolify’s UI and workflows instead.

## 📦 What's Included

This Coolify Docker Compose stack includes four services:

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

- A **Coolify** instance where you can deploy Docker Compose stacks
- Environment variables configured in Coolify (see your stack’s environment / `.env`)

### Access the Services

Use the URLs and domains you configure in Coolify (e.g. SERVICE_URL_WORDPRESS, SERVICE_FQDN_FILEBROWSER, SERVICE_FQDN_ADMINER). Coolify will expose these according to your proxy and domain setup.

---

## ⚠️ IMPORTANT: Stop FileBrowser and Adminer After Build

**Once you have finished building and configuring your website, stop the FileBrowser and Adminer containers in Coolify to increase security.**

- **FileBrowser** gives direct access to your WordPress files and is a high-risk target if left exposed.
- **Adminer** gives full database access and should not remain running in production.

In Coolify: open your stack → stop the **FileBrowser** and **Adminer** services. You can start them again temporarily when you need to manage files or the database, then stop them when done.

---

## 🔐 Getting FileBrowser Credentials

**IMPORTANT**: FileBrowser creates default credentials on first startup. You **MUST** retrieve these from the **FileBrowser container logs in Coolify**.

### How to get the credentials in Coolify

1. In Coolify, open your **project** and the **WordPress stack** (Docker Compose application).
2. Find the **FileBrowser** service/container.
3. Open **Logs** for that container (e.g. “Container logs” or “Logs” tab).
4. Look for lines similar to:

   ```
   Using database: /database/filebrowser.db
   Creating new database
   Username: admin
   Password: admin
   ```

If you don’t see them on first load, scroll the log or wait for the next startup; the credentials are printed when FileBrowser initializes its database.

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

The stack uses four persistent volumes (managed by Coolify):

- `wordpress-files`: WordPress installation files (accessible via FileBrowser)
- `mariadb-data`: Database files
- `filebrowser-config`: FileBrowser configuration
- `filebrowser-database`: FileBrowser user database

## 🔧 Managing the Stack in Coolify

Use **Coolify** for all operations—do not run `docker-compose` yourself:

- **Logs**: Open the app in Coolify and use the **Logs** view for each service (WordPress, MariaDB, FileBrowser, Adminer).
- **Restart / Stop / Start**: Use the stack or service controls in the Coolify UI.
- **Status**: Check the service status and health in Coolify’s dashboard.
- **Updates**: Trigger rebuild/redeploy or image updates from Coolify as per your workflow.

## 🛡️ Security Best Practices

1. **Stop FileBrowser and Adminer after build**: Once the site is set up, stop these containers in Coolify and only start them when you need to manage files or the database (see important note above).
2. **Change Default Passwords**: Always change FileBrowser's default `admin/admin` credentials
3. **Use Strong Passwords**: Set complex passwords in your `.env` file
4. **Secure Environment Variables**: Never commit `.env` file to version control
5. **Restrict Access**: Use firewall rules or reverse proxy authentication
6. **Regular Updates**: Use Coolify to update or rebuild the stack when new image versions are available.
7. **Backup Regularly**: Backup the volumes (e.g. via Coolify or your host), especially `wordpress-files` and `mariadb-data`.

## 🔄 Updating Services

Use Coolify to redeploy or update the stack (e.g. rebuild, pull new images, or adjust the compose file and redeploy). Do not run `docker-compose` manually.

## 🐛 Troubleshooting

### FileBrowser Won't Start

In Coolify, open **Logs** for the FileBrowser container and check for errors.

### Can't Connect to Database

1. In Coolify, confirm the MariaDB service is running and healthy.
2. Check MariaDB container logs in Coolify.
3. Verify environment variables for the stack are set correctly in Coolify.

### WordPress Installation Loop

Clear browser cache and cookies, then try again.

### Lost FileBrowser Password

Reset by removing the FileBrowser database volume. In Coolify you may need to use the server/console or volume management to remove the `filebrowser-database` volume, then redeploy so FileBrowser recreates it. After redeploy, get the new credentials from the **FileBrowser container logs in Coolify**.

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
