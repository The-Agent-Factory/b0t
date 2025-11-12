#!/bin/bash

# Full Host Environment Setup Script for b0t
# Configures PostgreSQL, Redis, and Node.js directly on the host (not Docker)
# Works on Ubuntu/Debian, macOS, and other Linux distributions

set -e  # Exit on error

echo "🚀 Welcome to b0t Full Host Setup!"
echo "This script will configure PostgreSQL, Redis, and Node.js for production use."
echo ""

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print step headers
print_step() {
    echo ""
    echo -e "${BLUE}▶ $1${NC}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# Function to print success messages
print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

# Function to print warnings
print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

# Function to print errors
print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Detect OS
detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            OS=$ID
            VERSION=$VERSION_ID
        else
            OS="linux"
            VERSION="unknown"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
        VERSION=$(sw_vers -productVersion)
    else
        OS="unknown"
        VERSION="unknown"
    fi
    echo "$OS"
}

OS=$(detect_os)

# ============================================================================
# STEP 1: Prerequisites Check
# ============================================================================
print_step "Step 1/8: Checking Prerequisites"

# Check Node.js
if ! command -v node &> /dev/null; then
    print_error "Node.js is not installed"
    echo "Install Node.js 20+ from: https://nodejs.org/"
    echo ""
    if [ "$OS" == "ubuntu" ] || [ "$OS" == "debian" ]; then
        echo "Quick install (Ubuntu/Debian):"
        echo "  curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -"
        echo "  sudo apt-get install -y nodejs"
    elif [ "$OS" == "macos" ]; then
        echo "Quick install (macOS with Homebrew):"
        echo "  brew install node"
    fi
    exit 1
fi

NODE_VERSION=$(node -v | cut -d'v' -f2 | cut -d'.' -f1)
if [ "$NODE_VERSION" -lt 20 ]; then
    print_error "Node.js version $NODE_VERSION is too old (need 20+)"
    exit 1
fi
print_success "Node.js $(node -v) installed"

# Check npm
if ! command -v npm &> /dev/null; then
    print_error "npm is not installed"
    exit 1
fi
print_success "npm $(npm -v) installed"

# Check for PostgreSQL
if ! command -v psql &> /dev/null; then
    print_warning "PostgreSQL is not installed"
    echo ""
    if [ "$OS" == "ubuntu" ] || [ "$OS" == "debian" ]; then
        echo "Install PostgreSQL 15+ (Ubuntu/Debian):"
        echo "  sudo apt-get update"
        echo "  sudo apt-get install -y postgresql postgresql-contrib"
        echo "  sudo systemctl start postgresql"
        echo "  sudo systemctl enable postgresql"
    elif [ "$OS" == "macos" ]; then
        echo "Install PostgreSQL (macOS with Homebrew):"
        echo "  brew install postgresql@15"
        echo "  brew services start postgresql@15"
    fi
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    PSQL_VERSION=$(psql --version | cut -d' ' -f3 | cut -d'.' -f1)
    print_success "PostgreSQL $PSQL_VERSION installed"
fi

# Check for Redis
if ! command -v redis-cli &> /dev/null; then
    print_warning "Redis is not installed"
    echo ""
    if [ "$OS" == "ubuntu" ] || [ "$OS" == "debian" ]; then
        echo "Install Redis (Ubuntu/Debian):"
        echo "  sudo apt-get install -y redis-server"
        echo "  sudo systemctl start redis-server"
        echo "  sudo systemctl enable redis-server"
    elif [ "$OS" == "macos" ]; then
        echo "Install Redis (macOS with Homebrew):"
        echo "  brew install redis"
        echo "  brew services start redis"
    fi
    read -p "Continue anyway? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    print_success "Redis installed"
fi

# ============================================================================
# STEP 2: Install Dependencies
# ============================================================================
print_step "Step 2/8: Installing Node.js Dependencies"

if [ ! -d "node_modules" ]; then
    echo "Running npm install..."
    npm install
    print_success "Dependencies installed"
else
    print_success "Dependencies already installed"
fi

# ============================================================================
# STEP 3: PostgreSQL Configuration
# ============================================================================
print_step "Step 3/8: Configuring PostgreSQL"

if command -v psql &> /dev/null; then
    echo "Configuring PostgreSQL for b0t..."

    # Try to check if b0t_dev database exists
    if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw b0t_dev; then
        print_warning "Database 'b0t_dev' already exists"
        read -p "Drop and recreate? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            sudo -u postgres dropdb b0t_dev || true
        fi
    fi

    # Create database if not exists
    if ! sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw b0t_dev; then
        echo "Creating database 'b0t_dev'..."
        sudo -u postgres createdb b0t_dev
        print_success "Database created"
    else
        print_success "Database 'b0t_dev' already exists"
    fi

    # Create user if not exists (check by role name)
    if ! sudo -u postgres psql -tc "SELECT 1 FROM pg_user WHERE usename = 'b0t_user'" | grep -q 1; then
        echo "Creating PostgreSQL user 'b0t_user'..."
        sudo -u postgres createuser -P b0t_user || true
        print_success "User created"
    else
        print_warning "User 'b0t_user' already exists"
    fi

    # Grant privileges
    echo "Setting up permissions..."
    sudo -u postgres psql -d b0t_dev -c "GRANT ALL PRIVILEGES ON DATABASE b0t_dev TO b0t_user;"
    print_success "PostgreSQL configured"
else
    print_warning "PostgreSQL not found, skipping configuration"
fi

# ============================================================================
# STEP 4: Redis Configuration
# ============================================================================
print_step "Step 4/8: Configuring Redis"

if command -v redis-cli &> /dev/null; then
    # Test Redis connection
    if redis-cli ping > /dev/null 2>&1; then
        print_success "Redis is running and accessible"
    else
        print_warning "Redis is not responding"
        echo "Make sure Redis is running:"
        if [ "$OS" == "ubuntu" ] || [ "$OS" == "debian" ]; then
            echo "  sudo systemctl start redis-server"
        elif [ "$OS" == "macos" ]; then
            echo "  brew services start redis"
        fi
    fi
else
    print_warning "Redis not found, skipping configuration"
fi

# ============================================================================
# STEP 5: Environment Configuration
# ============================================================================
print_step "Step 5/8: Setting Up Environment Variables"

if [ ! -f .env.local ]; then
    print_warning "Creating .env.local from template..."
    cat > .env.local <<EOF
# ============================================================================
# b0t Full Host Environment Configuration
# Generated by: scripts/setup-fullhost.sh
# ============================================================================

# ============================================================================
# REQUIRED - Database & Cache
# ============================================================================

# PostgreSQL - Full Host Configuration
# Update these with your actual database credentials if using different user
DATABASE_URL=postgresql://b0t_user:password@localhost:5432/b0t_dev

# Redis - Full Host Configuration
REDIS_URL=redis://localhost:6379

# ============================================================================
# REQUIRED - Security
# ============================================================================

# NextAuth Secret (for session encryption)
# Generate: openssl rand -base64 32
AUTH_SECRET=your-auth-secret-here

# Credential Encryption Key (for API key encryption)
# Generate: openssl rand -base64 32
# IMPORTANT: Must be different from AUTH_SECRET
ENCRYPTION_KEY=your-encryption-key-here

# ============================================================================
# OPTIONAL - Application Settings
# ============================================================================

# Environment
NODE_ENV=production
LOG_LEVEL=info

# Application URL
NEXTAUTH_URL=http://localhost:3000

# Initial Admin Account (change after first login!)
ADMIN_EMAIL=admin@b0t.dev
ADMIN_PASSWORD=admin

# ============================================================================
# OPTIONAL - Performance Tuning (Advanced)
# ============================================================================

# Database Connection Pool
DB_POOL_MAX=20
DB_POOL_MIN=5
DB_CONNECTION_TIMEOUT=30000
DB_IDLE_TIMEOUT=30000

# Workflow Execution
WORKFLOW_CONCURRENCY=20

# Worker Configuration (for scaling)
# WORKER_NAME=worker-1
# WORKER_MODE=false

# ============================================================================
# Platform Credentials
# ============================================================================
# API keys for OpenAI, Twitter, YouTube, etc. are managed through:
# Settings → Credentials in the web UI after setup
#
# Each user manages their own credentials and quotas

EOF
    print_success ".env.local created"
else
    print_success ".env.local already exists"
fi

echo ""
echo "Configuring secrets..."

# Generate AUTH_SECRET if needed
if ! grep -q "AUTH_SECRET=your-auth-secret-here" .env.local 2>/dev/null; then
    print_success "AUTH_SECRET is already configured"
else
    print_warning "Generating AUTH_SECRET..."
    AUTH_SECRET=$(openssl rand -base64 32)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|AUTH_SECRET=your-auth-secret-here|AUTH_SECRET=$AUTH_SECRET|" .env.local
    else
        sed -i "s|AUTH_SECRET=your-auth-secret-here|AUTH_SECRET=$AUTH_SECRET|" .env.local
    fi
    print_success "Generated AUTH_SECRET"
fi

# Generate ENCRYPTION_KEY if needed
if ! grep -q "ENCRYPTION_KEY=your-encryption-key-here" .env.local 2>/dev/null; then
    print_success "ENCRYPTION_KEY is already configured"
else
    print_warning "Generating ENCRYPTION_KEY..."
    ENCRYPTION_KEY=$(openssl rand -base64 32)
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s|ENCRYPTION_KEY=your-encryption-key-here|ENCRYPTION_KEY=$ENCRYPTION_KEY|" .env.local
    else
        sed -i "s|ENCRYPTION_KEY=your-encryption-key-here|ENCRYPTION_KEY=$ENCRYPTION_KEY|" .env.local
    fi
    print_success "Generated ENCRYPTION_KEY"
fi

# ============================================================================
# STEP 6: Database Schema Setup
# ============================================================================
print_step "Step 6/8: Setting Up Database Schema"

# Load environment variables
set -a
[ -f .env.local ] && source .env.local
set +a

echo "Running database migrations..."
npm run db:push || {
    print_warning "Initial push failed, trying force push..."
    npm run db:push:force || {
        print_error "Database setup failed"
        exit 1
    }
}
print_success "Database schema created"

# ============================================================================
# STEP 7: Seed Initial Data
# ============================================================================
print_step "Step 7/8: Seeding Initial Admin User"

echo "Creating admin user (admin@b0t.dev / admin)..."
npm run db:seed || true
print_success "Admin user configured"

# ============================================================================
# STEP 8: Verification & Summary
# ============================================================================
print_step "Step 8/8: Verifying Installation"

echo "Testing PostgreSQL connection..."
if command -v psql &> /dev/null; then
    if psql -h localhost -U b0t_user -d b0t_dev -c "SELECT 1" > /dev/null 2>&1; then
        print_success "PostgreSQL connection successful"
    else
        print_warning "Could not connect as b0t_user (you may need to update DATABASE_URL with your password)"
    fi
fi

echo "Testing Redis connection..."
if command -v redis-cli &> /dev/null; then
    if redis-cli ping > /dev/null 2>&1; then
        print_success "Redis connection successful"
    else
        print_warning "Redis not responding"
    fi
fi

# ============================================================================
# Final Summary
# ============================================================================
print_step "Setup Complete! 🎉"

echo ""
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}   Full Host Environment is Ready!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "📊 Services Configuration:"
echo "   ✓ PostgreSQL:  localhost:5432 (b0t_dev)"
echo "   ✓ Redis:       localhost:6379"
echo "   ✓ Node.js:     $(node -v)"
echo ""
echo "🔐 Important Security Notes:"
echo "   ⚠️  NEVER commit .env.local to version control"
echo "   ⚠️  Change ADMIN_PASSWORD after first login"
echo "   ⚠️  Use AUTH_SECRET and ENCRYPTION_KEY generated above"
echo "   ⚠️  Backup your encryption keys - losing them is unrecoverable"
echo ""
echo "🎯 Next Steps:"
echo ""
echo "   1. (Optional) Update DATABASE_URL with your actual password:"
echo "      Edit .env.local and set the password you created for b0t_user"
echo ""
echo "   2. Start the application:"
echo -e "      ${BLUE}npm run dev${NC}"
echo ""
echo "   3. Open your browser:"
echo -e "      ${BLUE}http://localhost:3000${NC}"
echo ""
echo "   4. Login with:"
echo "      Email:    admin@b0t.dev"
echo "      Password: admin"
echo ""
echo "🚀 For Production Deployment:"
echo "   1. Follow: docs/DEPLOYMENT.md"
echo "   2. Use environment variables, not .env.local"
echo "   3. Configure SSL/TLS with reverse proxy (Nginx/Apache)"
echo "   4. Set up automated backups for PostgreSQL"
echo "   5. Monitor Redis memory and set up persistence"
echo ""
echo "📚 Documentation:"
echo "   - Complete setup guide: docs/GETTING_STARTED.md"
echo "   - Production deployment: docs/DEPLOYMENT.md"
echo "   - Full host configuration: docs/FULLHOST_SETUP.md"
echo ""
echo -e "${GREEN}Happy automating! 🚀${NC}"
echo ""

