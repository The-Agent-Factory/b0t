# Choosing Your Setup: Docker vs Full Host

This guide helps you choose the right setup method for your b0t workflow automation platform.

## Quick Comparison

| Feature | Docker Setup | Full Host Setup |
|---------|--------------|-----------------|
| **Setup Time** | ~5 minutes | ~10-15 minutes |
| **Isolation** | Complete (containerized) | Native (shared system) |
| **Performance** | Slight overhead | Better performance |
| **Complexity** | Lower (all in one) | Higher (manual services) |
| **Scaling** | Easier | More complex |
| **Development** | Recommended | Good |
| **Production** | Good | Recommended |
| **Resource Usage** | Higher (containers) | Lower (native) |
| **Maintenance** | Docker manages services | Manual service management |

## When to Use Docker Setup

✅ **Use Docker if you:**

- Are on macOS or Windows (easier than Linux native setup)
- Want complete isolation from your system
- Have Docker Desktop already installed
- Need to run multiple versions of PostgreSQL/Redis
- Want consistent environments (dev = staging = prod)
- Work in a team with different OS configurations
- Need to quickly tear down and rebuild
- Are learning or experimenting

👉 **Setup:** `bash scripts/first-time-setup.sh` or `npm run setup`

📖 **Guide:** [Docker Setup Guide](./DOCKER_SETUP.md)

## When to Use Full Host Setup

✅ **Use Full Host if you:**

- Are on Linux (Ubuntu, Debian, CentOS, etc.)
- Want better performance (no container overhead)
- Have PostgreSQL/Redis already installed on your system
- Are setting up for production deployment
- Need fine-grained control over service configurations
- Work with DevOps tools that manage native services
- Want to minimize resource consumption
- Are using containerized deployments elsewhere

👉 **Setup:** `bash scripts/setup-fullhost.sh` or `npm run setup:fullhost`

📖 **Guide:** [Full Host Setup Guide](./FULLHOST_SETUP.md)

## Operating System Recommendations

### macOS
**Recommended:** Docker Setup (`npm run setup`)
- Docker Desktop is the standard on macOS
- Easier than managing Homebrew services
- Better development experience

**Alternative:** Full Host with Homebrew (`npm run setup:fullhost`)
- If you already use Homebrew extensively
- If you want to avoid Docker overhead

### Ubuntu / Debian / Linux
**Recommended:** Full Host Setup (`npm run setup:fullhost`)
- Native performance
- Better resource utilization
- Aligns with production deployments

**Alternative:** Docker Setup (`npm run setup`)
- If you prefer container isolation
- If your team uses Docker containers

### Windows
**Recommended:** Docker Setup (`npm run setup`)
- Docker Desktop on Windows with WSL2
- Simplest native setup

### Docker already installed?
- Use Docker Setup for consistency

### No Docker, has native services?
- Use Full Host Setup

## Step-by-Step Decision Tree

```
Are you on Windows?
  YES → Use Docker Setup (npm run setup)
  NO → Continue...

Are you on macOS?
  YES → Use Docker Setup (npm run setup) [Recommended]
        BUT can use Full Host (npm run setup:fullhost)
  NO → Continue (on Linux)

Are you setting up for production?
  YES → Use Full Host Setup (npm run setup:fullhost)
  NO → Continue...

Do you already have PostgreSQL & Redis installed?
  YES → Use Full Host Setup (npm run setup:fullhost)
  NO → Use Docker Setup (npm run setup)
```

## Switching Between Setups

You can switch between setups, but be aware:

### From Docker to Full Host

```bash
# Backup your data from Docker
docker compose exec postgres pg_dump -U postgres b0t_dev > backup.sql

# Set up Full Host
npm run setup:fullhost

# Restore backup if needed
psql -U postgres b0t_dev < backup.sql
```

### From Full Host to Docker

```bash
# Backup your current database
pg_dump -U b0t_user b0t_dev > backup.sql

# Set up Docker
npm run setup

# Restore into Docker PostgreSQL
docker compose exec postgres psql -U postgres b0t_dev < backup.sql
```

## Common Issues by Setup Type

### Docker Setup Issues
- Docker not running
- Port 3000/5432/6379 already in use
- Insufficient disk space for images

### Full Host Setup Issues
- PostgreSQL/Redis not installed
- Service authentication failures
- Port conflicts with existing services
- File permission issues

See the respective guides for troubleshooting:
- [Docker Troubleshooting](./DOCKER_SETUP.md#troubleshooting)
- [Full Host Troubleshooting](./FULLHOST_SETUP.md#troubleshooting)

## Getting Help

If you're unsure about which setup to use:

1. Run `npm run setup` first (Docker setup)
2. If Docker isn't available or causes issues, use `npm run setup:fullhost`
3. Check the appropriate guide for your chosen setup
4. Open an issue with details about your environment

## See Also

- [Docker Setup Guide](./DOCKER_SETUP.md)
- [Full Host Setup Guide](./FULLHOST_SETUP.md)
- [Getting Started Guide](./GETTING_STARTED.md)
- [Deployment Guide](./DEPLOYMENT.md)

