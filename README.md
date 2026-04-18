# MEPA - Rails Application

A modern Rails application built with Rails 8.1, using SQLite with Litestream for production database backup and Hetzner Object Storage for file storage.

## Features

- **Rails 8.1** with modern features
- **SQLite** for database (production-ready with Litestream)
- **Litestream** for continuous database backup
- **Hetzner Object Storage** for file uploads
- **Kamal** for deployment
- **Tailwind CSS** for styling
- **Hotwire** (Turbo + Stimulus) for interactivity
- **Devise** for authentication
- **Avo** for admin interface
- **Solid Queue** for background jobs
- **Solid Cache** for caching
- **Solid Cable** for WebSockets

## Architecture

This application uses a modern, cost-effective architecture:

- **Database**: SQLite with multiple databases for better performance
  - `production.sqlite3` - Main application data
  - `production_cache.sqlite3` - Rails cache
  - `production_queue.sqlite3` - Background jobs
  - `production_cable.sqlite3` - Action Cable
- **Backup**: Litestream provides continuous backup to Hetzner Object Storage
- **File Storage**: Hetzner Object Storage (S3-compatible) for Active Storage
- **Deployment**: Kamal with Docker containers on Hetzner Cloud

## Prerequisites

- Ruby 3.3.10
- Node.js (for asset pipeline)
- Docker (for deployment)
- Kamal gem (`gem install kamal`)

## Local Development

### Initial Setup

```bash
# Clone the repository
git clone <repository-url>
cd mepa

# Install dependencies
bundle install

# Setup database
bin/rails db:setup

# Install JavaScript dependencies (if any)
bin/rails assets:precompile

# Start the development server
bin/dev
```

### Development Commands

```bash
# Run the development server
bin/dev

# Run tests
bin/rails test
bin/rails test:system

# Database operations
bin/rails db:migrate
bin/rails db:seed
bin/rails db:reset

# Rails console
bin/rails console

# Code quality
bundle exec standardrb
bundle exec brakeman
bundle exec bundle-audit
```

### Environment Variables

The app uses `mise` for managing environment variables and runtime versions:

```bash
# Install mise: https://mise.jdx.dev/getting-started.html
# Copy the template and customize
cp .mise.toml.example .mise.toml
# Edit .mise.toml with your values (this file is git-ignored)
# Activate the environment
mise install && mise env
```

## Deployment

This application is designed to be deployed on **Hetzner Cloud** using **Kamal** for orchestration.

### Deployment Setup

1. **Set up Hetzner Cloud VPS**:
   - Create Ubuntu 22.04 server (CX21 or higher)
   - Configure SSH keys and firewall (ports 22, 80, 443)
   - Install Docker on server

2. **Configure Hetzner Object Storage**:
   - Create Object Storage project
   - Create two buckets: one for files, one for backups
   - Generate access credentials

3. **Configure environment variables** (in `.mise.toml` or shell):
   ```bash
   KAMAL_REGISTRY_PASSWORD=your_registry_token
   HETZNER_ACCESS_KEY=your_access_key
   HETZNER_SECRET_KEY=your_secret_key
   ```

4. **Update `config/deploy.yml`** with your server IP, domain, and bucket names

5. **Deploy**:
   ```bash
   kamal setup
   kamal deploy
   kamal accessory boot litestream  # Start backup service
   ```

### What You Need

- **Hetzner Cloud VPS** (CX21 or higher recommended)
- **Hetzner Object Storage** with two buckets:
  - One for file uploads (Active Storage)
  - One for database backups (Litestream)
- **Domain name** pointed to your server
- **Container registry** (GitHub Container Registry or Docker Hub)

### Key Benefits of This Setup

✅ **Cost-effective**: Hetzner provides excellent price/performance  
✅ **Simple**: Single server deployment with SQLite  
✅ **Reliable**: Continuous database backup with Litestream  
✅ **Fast**: SQLite performance + efficient backup strategy  
✅ **Scalable**: Can handle substantial traffic on a single server  
✅ **Secure**: SSL, encrypted backups, secure file storage  

## Production Operations

### Essential Commands

```bash
# Deployment
kamal deploy                     # Deploy new version
kamal rollback                   # Rollback if needed
kamal accessory boot litestream  # Start backup service

# Monitoring
kamal app logs -f               # Follow application logs
kamal accessory logs litestream # Backup service logs
curl https://your-domain.com/up # Health check

# Rails operations
kamal console                   # Rails console
kamal dbc                      # Database console
kamal app exec "bin/rails db:migrate"  # Run migrations

# Database restore (if needed)
kamal app stop
kamal accessory exec litestream "litestream restore -config /etc/litestream.yml -if-replica-exists /data/production.sqlite3"
kamal app boot
```

### Troubleshooting

```bash
# Service management
kamal app restart                       # Restart application
kamal accessory restart litestream      # Restart backup service

# Debug issues
kamal app exec bash                     # Shell into container
kamal config                           # Validate configuration

# Check backups
kamal accessory exec litestream "litestream snapshots -config /etc/litestream.yml /data/production.sqlite3"
```

## Database Strategy: Why SQLite?

This application uses SQLite in production, which might seem unusual but offers significant advantages:

### Advantages
- **Performance**: Faster than networked databases for read-heavy workloads
- **Simplicity**: No separate database server to manage
- **Cost**: Reduced infrastructure costs
- **Backup**: Simple file-based backups with Litestream
- **ACID**: Full transaction support
- **Concurrent**: Handles multiple readers efficiently

### When SQLite Works Well
- Single server deployments
- Read-heavy applications
- Small to medium data sizes (< 100GB)
- Applications with predictable load patterns

### When to Consider PostgreSQL
- Multiple application servers needed
- Heavy concurrent write workloads
- Complex queries requiring advanced features
- Team preference for traditional setup

## File Storage: Hetzner Object Storage

Active Storage is configured to use Hetzner's S3-compatible Object Storage:

- **Cost-effective**: Competitive pricing
- **European**: Data stays in Europe (GDPR-friendly)
- **S3-compatible**: Standard API, easy migration
- **Integrated**: Seamless with Rails Active Storage

## Backup Strategy

### Database Backups (Litestream)
- **Continuous**: Real-time replication to Object Storage
- **Point-in-time**: Restore to any point in time
- **Automated**: No manual backup processes needed
- **Efficient**: Only changes are synchronized

### File Backups
- Files stored in Hetzner Object Storage are automatically replicated
- Consider additional backup strategy if needed

## Security

### Production Security Features
- **SSL/TLS**: Automatic Let's Encrypt certificates
- **Force SSL**: All traffic redirected to HTTPS
- **Secure Headers**: Security headers configured
- **Database**: SQLite files not web-accessible
- **Secrets**: Environment variables for sensitive data

### Best Practices Implemented
- No secrets in version control
- SSH key authentication
- Firewall configured (ports 22, 80, 443 only)
- Regular security updates via automated deployment

## Monitoring and Observability

The application includes:
- **Health checks**: `/up` endpoint for load balancers
- **Logging**: Structured logging to stdout
- **Error tracking**: Built-in Rails error pages
- **Performance**: Rails metrics and profiling tools

Consider adding:
- **APM**: New Relic, Skylight, or DataDog
- **Uptime**: Pingdom, StatusPage, or UptimeRobot
- **Log aggregation**: Centralized logging solution

## Development Workflow

### Code Quality
- **StandardRB**: Ruby style guide enforcement
- **Brakeman**: Security vulnerability scanning
- **Bundle Audit**: Gem vulnerability checking

### Testing
- **Minitest**: Unit and integration tests
- **Capybara**: System tests with real browser
- **CI/CD**: GitHub Actions workflow recommended

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and linting
5. Submit a pull request

## Support

- **Kamal Documentation**: https://kamal-deploy.org/
- **Litestream Documentation**: https://litestream.io/
- **Hetzner Cloud**: https://docs.hetzner.cloud/
- **Application Issues**: Check `kamal app logs`
- **Infrastructure Issues**: Check server and service logs

## Technology Stack

### Backend
- **Rails 8.1**: Web framework
- **SQLite**: Database
- **Litestream**: Database backup
- **Puma**: Web server
- **Thruster**: HTTP acceleration
- **Mise**: Environment variable and runtime management

### Frontend
- **Tailwind CSS**: Styling framework
- **Turbo**: Page navigation and updates
- **Stimulus**: JavaScript framework
- **Importmap**: JavaScript module management

### Infrastructure
- **Docker**: Containerization
- **Kamal**: Deployment orchestration
- **Hetzner Cloud**: Server hosting
- **Hetzner Object Storage**: File storage
- **Let's Encrypt**: SSL certificates

### Authentication & Admin
- **Devise**: User authentication
- **Devise Invitable**: User invitations
- **Avo**: Admin interface

### Background Processing
- **Solid Queue**: Background jobs
- **Solid Cache**: Caching layer
- **Solid Cable**: WebSocket connections

## License

[Add your license information here]

## Credits

Built with ❤️ using modern Rails practices and deployed on Hetzner Cloud infrastructure.