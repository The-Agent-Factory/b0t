# Full Host Environment Setup

This guide explains how to set up the b0t workflow automation platform in a **full host environment** where PostgreSQL, Redis, and Node.js run directly on your operating system (not in Docker containers).

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Installation Steps](#installation-steps)
3. [Configuration](#configuration)
4. [Verification](#verification)
5. [Troubleshooting](#troubleshooting)
6. [Upgrading](#upgrading)
7. [Security Considerations](#security-considerations)

## Prerequisites

Before starting, ensure you have:

- **Node.js 20+** ([install from nodejs.org](https://nodejs.org/))
- **PostgreSQL 15+** (database engine)
- **Redis 7+** (cache & queue)
- **Git** (for cloning the repository)
- **OpenSSL** (for generating secrets)

### Installation by Operating System

#### Ubuntu/Debian

```bash
# Update package manager
sudo apt-get update
sudo apt-get upgrade -y

# Install Node.js 20 LTS
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs

# Install PostgreSQL
sudo apt-get install -y postgresql postgresql-contrib

# Install Redis
sudo apt-get install -y redis-server

# Start services on boot
sudo systemctl enable postgresql
sudo systemctl enable redis-server
sudo systemctl start postgresql
sudo systemctl start redis-server
```

#### macOS (with Homebrew)

```bash
# Install Homebrew (if not already installed)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Node.js
brew install node

# Install PostgreSQL
brew install postgresql@15
brew services start postgresql@15

# Install Redis
brew install redis
brew services start redis
```

#### Other Linux Distributions

Check your distribution's package manager documentation for:
- `nodejs` or `node` package
- `postgresql` or `postgres` package
- `redis` or `redis-server` package

Then start the services:

```bash
sudo systemctl start postgresql
sudo systemctl start redis
sudo systemctl enable postgresql
sudo systemctl enable redis
```

## Installation Steps

### 1. Clone the Repository

```bash
git clone https://github.com/the-agent-factory/b0t.git
cd b0t
```

### 2. Run the Setup Script

The automated setup script handles most configuration:

```bash
bash scripts/setup-fullhost.sh
```

This script will:

- ✅ Check prerequisites (Node.js, PostgreSQL, Redis)
- ✅ Install npm dependencies
- ✅ Create PostgreSQL database and user
- ✅ Configure Redis
- ✅ Generate environment secrets
- ✅ Run database migrations
- ✅ Create initial admin user

### 3. (Manual) Update Database Credentials (Optional)

If you created a password for the `b0t_user` PostgreSQL user, update `.env.local`:

```bash
# Edit the DATABASE_URL in .env.local with your password
DATABASE_URL=postgresql://b0t_user:YOUR_PASSWORD@localhost:5432/b0t_dev
```

## Configuration

### Environment Variables

The setup script creates `.env.local` with the following key variables:

```env
# Database
DATABASE_URL=postgresql://b0t_user:password@localhost:5432/b0t_dev

# Cache
REDIS_URL=redis://localhost:6379

# Secrets (auto-generated)
AUTH_SECRET=<random-base64>
ENCRYPTION_KEY=<random-base64>

# Application
NODE_ENV=production
NEXTAUTH_URL=http://localhost:3000
```

### Advanced Configuration

For high-traffic deployments, adjust connection pooling:

```env
# Database Pool Settings
DB_POOL_MAX=50           # Max connections (default: 20)
DB_POOL_MIN=10           # Min connections (default: 5)

# Workflow Execution
WORKFLOW_CONCURRENCY=50  # Max concurrent workflows (default: 20)
```

See `.env.example` for all available options.

## Verification

### Verify Services are Running

```bash
# Check PostgreSQL
psql -U postgres -d b0t_dev -c "SELECT 1"

# Check Redis
redis-cli ping
# Output: PONG

# Check Node.js
node -v
npm -v
```

### Start the Application

```bash
# Start development server
npm run dev

# Or start production build
npm run build
npm start
```

The application will be available at: **http://localhost:3000**

### Login Credentials

- **Email:** `admin@b0t.dev`
- **Password:** `admin`

⚠️ **Change these immediately after first login!**

## Troubleshooting

### PostgreSQL Issues

**Error: "could not connect to server"**

```bash
# Check if PostgreSQL is running
sudo systemctl status postgresql

# Start if stopped
sudo systemctl start postgresql

# Check PostgreSQL logs
sudo tail -f /var/log/postgresql/postgresql.log
```

**Error: "FATAL: Ident authentication failed"**

The `b0t_user` may need a password configured:

```bash
# Set password for b0t_user
sudo -u postgres psql -c "ALTER USER b0t_user WITH PASSWORD 'newpassword';"

# Update .env.local
# DATABASE_URL=postgresql://b0t_user:newpassword@localhost:5432/b0t_dev
```

### Redis Issues

**Error: "Redis is not responding"**

```bash
# Check if Redis is running
sudo systemctl status redis-server

# Start if stopped
sudo systemctl start redis-server

# Check Redis logs
redis-cli info
```

**Error: "Connection refused at 127.0.0.1:6379"**

Redis might be listening on a Unix socket instead:

```bash
# Test connection
redis-cli -s /var/run/redis/redis.sock ping
```

Update `REDIS_URL` in `.env.local` if needed:

```env
REDIS_URL=unix:///var/run/redis/redis.sock
```

### Database Migration Fails

```bash
# Force push schema (only if you're comfortable resetting the database)
npm run db:push:force

# Or check migration status
npm run db:generate
```

### Port Already in Use

```bash
# Check what's using port 3000
lsof -i :3000

# Kill the process (use PID from above)
kill -9 <PID>

# Or change the port
PORT=3001 npm run dev
```

## Upgrading

### Update b0t Code

```bash
git pull origin main
npm install
npm run db:push
npm run build
```

### Upgrade PostgreSQL

⚠️ **Backup your database first:**

```bash
# Backup database
pg_dump -U postgres b0t_dev > b0t_backup.sql

# Then upgrade PostgreSQL through your package manager
# Ubuntu/Debian: sudo apt-get install postgresql-16
# macOS: brew upgrade postgresql@15

# Restore if needed
psql -U postgres b0t_dev < b0t_backup.sql
```

### Upgrade Redis

Redis has no persistent data loss on upgrade:

```bash
# Ubuntu/Debian
sudo systemctl stop redis-server
sudo apt-get install --upgrade redis-server
sudo systemctl start redis-server

# macOS
brew upgrade redis
brew services restart redis
```

## Security Considerations

### Protecting Secrets

1. **Never commit `.env.local` to git:**

   ```bash
   # .gitignore should contain:
   .env.local
   ```

2. **Backup encryption keys:**

   ```bash
   # Store AUTH_SECRET and ENCRYPTION_KEY securely:
   # - Password manager
   # - Secret management system (AWS Secrets Manager, HashiCorp Vault)
   # - Encrypted USB drive (for offline backup)
   ```

3. **Use strong database password:**

   ```bash
   sudo -u postgres psql
   \password b0t_user
   # Enter strong password
   ```

4. **Enable PostgreSQL SSL:**

   Production deployments should use SSL for database connections:

   ```bash
   # Generate self-signed certificate (development)
   openssl req -x509 -newkey rsa:4096 -keyout server.key -out server.crt -days 365

   # Configure PostgreSQL (see PostgreSQL documentation)
   ```

5. **Configure Redis authentication:**

   ```bash
   # Edit /etc/redis/redis.conf
   requirepass your-strong-password

   # Update REDIS_URL:
   REDIS_URL=redis://:your-strong-password@localhost:6379
   ```

### Firewall Configuration

For production deployments:

```bash
# Only expose port 3000 (the web application)
sudo ufw allow 3000/tcp

# PostgreSQL and Redis should be accessible only locally
sudo ufw deny 5432/tcp
sudo ufw deny 6379/tcp
```

## Production Deployment Checklist

- [ ] Set `NODE_ENV=production`
- [ ] Configure proper `NEXTAUTH_URL` (your domain)
- [ ] Use strong, unique `AUTH_SECRET` and `ENCRYPTION_KEY`
- [ ] Set up reverse proxy (Nginx/Apache) with SSL/TLS
- [ ] Configure automated PostgreSQL backups
- [ ] Enable Redis persistence (`appendonly yes`)
- [ ] Monitor disk space and resource usage
- [ ] Set up log rotation
- [ ] Configure process manager (systemd, PM2, etc.)
- [ ] Set up health checks and monitoring

## See Also

- [Getting Started Guide](./GETTING_STARTED.md)
- [Docker Setup Alternative](./DOCKER_SETUP.md)
- [Deployment Guide](./DEPLOYMENT.md)
- [Configuration Reference](./.env.example)

