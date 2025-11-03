Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # ============================================================================
  # PRODUCTION ENVIRONMENT VARIABLES
  # ============================================================================
  # The following environment variables are required/used in production:
  #
  # Database Configuration:
  #   VINIFERA_DATABASE_HOST        - Database host (default: localhost)
  #   VINIFERA_DATABASE_USER        - Database username (default: postgres)
  #   VINIFERA_DATABASE_PASSWORD    - Database password (default: '')
  #   RAILS_MAX_THREADS             - Max database connection pool size (default: 5)
  #
  # Redis Configuration:
  #   REDIS_URL                     - Redis URL for general use (default: redis://localhost:6379/1)
  #   SIDEKIQ_REDIS_URL            - Redis URL for Sidekiq (default: redis://localhost:6379/2)
  #
  # Rails Configuration:
  #   RAILS_ENV                     - Rails environment (production)
  #   RAILS_MASTER_KEY             - Master key for credentials
  #   RAILS_SERVE_STATIC_FILES     - Enable static file serving
  #   RAILS_LOG_TO_STDOUT          - Log to STDOUT
  #   RAILS_MIN_THREADS            - Minimum Puma threads (default: RAILS_MAX_THREADS)
  #
  # Server Configuration:
  #   PORT                          - Application port (default: 3000)
  #   PIDFILE                       - PID file location (default: tmp/pids/server.pid)
  #   WEB_CONCURRENCY              - Number of Puma workers (default: 2)
  #
  # GitHub Integration:
  #   GITHUB_ACCESS_TOKEN          - GitHub API access token
  #   VINIFERA_ORG_NAME            - GitHub organization name to monitor
  #   VINIFERA_SYNC_USER_ACTIVITY  - Enable user activity syncing (boolean)
  #   VINIFERA_ENABLE_FORK_SCANNING - Enable fork scanning (boolean)
  #   VINIFERA_ENABLE_BIG_FORK_SCANNING - Enable scanning of large forks (boolean)
  #
  # Slack Notifications:
  #   SLACK_UPDATES_GROUP_URL      - Slack webhook for general updates
  #   SLACK_TARGETS_GROUP_URL      - Slack webhook for target notifications
  #   SLACK_USER_TRACKING_GROUP_URL - Slack webhook for user tracking
  #   SLACK_VINIFERA_VIOLATION_GROUP_URL - Slack webhook for violations
  #   SLACK_ERROR_GROUP_URL        - Slack webhook for errors
  #
  # PagerDuty Integration:
  #   ENABLE_PAGER_DUTY_TRIGGER    - Enable PagerDuty notifications (boolean)
  #   DEFAULT_PD_INTEGRATION_KEY   - Default PagerDuty integration key
  #
  # Docker Configuration:
  #   DOCKER_CLIENT_CERT_PATH      - Path to Docker client certificates
  # ============================================================================

  # Code is not reloaded between requests.
  config.cache_classes = true

  # Eager load code on boot. This eager loads most of Rails and
  # your application in memory, allowing both threaded web servers
  # and those relying on copy on write to perform better.
  # Rake tasks automatically ignore this option for performance.
  config.eager_load = true

  # Full error reports are disabled and caching is turned on.
  config.consider_all_requests_local       = false

  # Ensures that a master key has been made available in either ENV["RAILS_MASTER_KEY"]
  # or in config/master.key. This key is used to decrypt credentials (and other encrypted files).
  # config.require_master_key = true

  # Disable serving static files from the `/public` folder by default since
  # Apache or NGINX already handles this.
  config.public_file_server.enabled = ENV['RAILS_SERVE_STATIC_FILES'].present?

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.action_controller.asset_host = 'http://assets.example.com'

  # Specifies the header that your server uses for sending files.
  # config.action_dispatch.x_sendfile_header = 'X-Sendfile' # for Apache
  # config.action_dispatch.x_sendfile_header = 'X-Accel-Redirect' # for NGINX

  # Store uploaded files on the local file system (see config/storage.yml for options).
  config.active_storage.service = :local

  # Mount Action Cable outside main process or domain.
  # config.action_cable.mount_path = nil
  # config.action_cable.url = 'wss://example.com/cable'
  # config.action_cable.allowed_request_origins = [ 'http://example.com', /http:\/\/example.*/ ]

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  # config.force_ssl = true

  # Use the lowest log level to ensure availability of diagnostic information
  # when problems arise.
  # Vinifera is write heavy application, we don't need db query increasing logs
  config.log_level = :info

  # Prepend all log lines with the following tags.
  config.log_tags = [ :request_id ]

  # Use a different cache store in production.
  # config.cache_store = :mem_cache_store

  # Use a real queuing backend for Active Job (and separate queues per environment).
  # config.active_job.queue_adapter     = :resque
  # config.active_job.queue_name_prefix = "vinifera_production"

  config.action_mailer.perform_caching = false

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Send deprecation notices to registered listeners.
  config.active_support.deprecation = :notify

  # Use default logging formatter so that PID and timestamp are not suppressed.
  config.log_formatter = ::Logger::Formatter.new

  # Use a different logger for distributed setups.
  # require 'syslog/logger'
  # config.logger = ActiveSupport::TaggedLogging.new(Syslog::Logger.new 'app-name')

  if ENV["RAILS_LOG_TO_STDOUT"].present?
    logger           = ActiveSupport::Logger.new(STDOUT)
    logger.formatter = config.log_formatter
    config.logger    = ActiveSupport::TaggedLogging.new(logger)
  end

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Inserts middleware to perform automatic connection switching.
  # The `database_selector` hash is used to pass options to the DatabaseSelector
  # middleware. The `delay` is used to determine how long to wait after a write
  # to send a subsequent read to the primary.
  #
  # The `database_resolver` class is used by the middleware to determine which
  # database is appropriate to use based on the time delay.
  #
  # The `database_resolver_context` class is used by the middleware to set
  # timestamps for the last write to the primary. The resolver uses the context
  # class timestamps to determine how long to wait before reading from the
  # replica.
  #
  # By default Rails will store a last write timestamp in the session. The
  # DatabaseSelector middleware is designed as such you can define your own
  # strategy for connection switching and pass that into the middleware through
  # these configuration options.
  # config.active_record.database_selector = { delay: 2.seconds }
  # config.active_record.database_resolver = ActiveRecord::Middleware::DatabaseSelector::Resolver
  # config.active_record.database_resolver_context = ActiveRecord::Middleware::DatabaseSelector::Resolver::Session
end
