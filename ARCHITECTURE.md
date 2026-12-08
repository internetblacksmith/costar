# CoStar Architecture Documentation

This document provides a comprehensive overview of CoStar's production-ready architecture, design patterns, and implementation details.

## 🏗️ System Architecture Overview

CoStar is built with a resilient, layered architecture that emphasizes security, performance, and maintainability:

```
┌─────────────────────────────────────────────────────────────────┐
│                        Frontend Layer                           │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │   HTMX Client   │  │  Modern CSS     │  │  ERB Templates  │ │
│  │   Dynamic UI    │  │  Responsive     │  │  Server-side    │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Security Middleware                        │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │  Rack::Attack   │  │   Rack::SSL     │  │ Rack::Protection│ │
│  │ Rate Limiting   │  │ HTTPS Enforce   │  │ Security Headers│ │
│  │ + Client Throttle │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                      Application Layer                          │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │ API Controllers │  │  Input Handlers │  │ Health Checks   │ │
│  │ CORS & Routing  │  │  Validation     │  │ Monitoring      │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                       Service Layer                             │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │ Resilient TMDB  │  │   TMDB Service  │  │ Comparison Svc  │ │
│  │ Circuit Breaker │  │   Caching       │  │ Timeline Logic  │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │Simple Throttler │  │Timeline Builder │  │ Cache Cleaner   │ │
│  │ Outbound Limits │  │ Optimized Render│  │ TTL Cleanup     │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Infrastructure Layer                         │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │  Redis Cache    │  │ Structured Log  │  │ Error Tracking  │ │
│  │ Connection Pool │  │ Performance     │  │ Sentry Monitor  │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
                                │
                                ▼
┌─────────────────────────────────────────────────────────────────┐
│                      External Services                          │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐ │
│  │   TMDB API      │  │   Sentry API    │  │   Redis Server  │ │
│  │  Movie Data     │  │ Error Tracking  │  │ Cache Storage   │ │
│  └─────────────────┘  └─────────────────┘  └─────────────────┘ │
└─────────────────────────────────────────────────────────────────┘
```

## 🧩 Core Components

### 1. Frontend Layer

#### HTMX-Powered Dynamic UI
```erb
<!-- views/index.erb -->
<form hx-get="/api/actors/search" 
      hx-trigger="input changed delay:300ms"
      hx-target="#suggestions">
  <input type="text" name="q" placeholder="Search actors...">
</form>
```

**Key Features:**
- HTMX 2.0.11, self-hosted at `public/js/vendor/htmx.min.js` (no CDN)
- Server-side rendering with dynamic updates
- ERB output is HTML-escaped by default (`set :erb, escape_html: true`); use `<%== %>` only for deliberate markup and the `js_string` helper for values embedded in JavaScript
- No JavaScript framework dependencies
- Progressive enhancement approach
- SEO-friendly implementation

#### CSS Architecture & Design System

CoStar features a comprehensive CSS architecture built on modern principles and methodologies for scalability, maintainability, and performance.

```
CSS Architecture Structure:
css/
├── main.css              # Main entry point - imports all stylesheets
├── base/                 # Foundation layer (ITCSS methodology)
│   ├── reset.css        # Modern CSS reset for cross-browser consistency
│   ├── variables.css    # CSS custom properties & design tokens
│   └── typography.css   # Typography system and font definitions
├── components/          # Component-specific styles
│   ├── header.css       # Header component styling
│   ├── search.css       # Search functionality and autocomplete
│   ├── timeline.css     # Timeline visualization components
│   ├── movies.css       # Movie cards and list styling
│   ├── loading.css      # Loading states and animations
│   ├── footer.css       # Footer component
│   ├── actor-portrait.css # Actor portrait styling
│   └── mdc-overrides.css # Material Design Component overrides
├── utilities/           # Utility classes and animations
│   ├── helpers.css      # Single-purpose utility classes
│   ├── animations.css   # Keyframes and animation classes
│   └── performance.css  # Performance optimization utilities
├── responsive.css       # Responsive breakpoints and media queries
├── modern-ui.css       # Modern UI enhancements and progressive features
└── themes/             # Theme support directory
```

**ITCSS Methodology Implementation:**
```css
/* 1. Settings - CSS custom properties and design tokens */
:root {
  /* Color System */
  --color-primary-50: #e3f2fd;
  --color-primary-500: #2196f3;
  --color-primary-900: #0d47a1;
  
  /* Spacing System (8px grid) */
  --spacing-xs: 0.25rem;  /* 4px */
  --spacing-sm: 0.5rem;   /* 8px */
  --spacing-md: 1rem;     /* 16px */
  --spacing-lg: 1.5rem;   /* 24px */
  --spacing-xl: 2rem;     /* 32px */
  
  /* Typography Scale */
  --font-size-sm: 0.875rem;
  --font-size-base: 1rem;
  --font-size-lg: 1.125rem;
  --font-size-xl: 1.25rem;
  
  /* Animation Timing */
  --transition-fast: 150ms ease-out;
  --transition-normal: 250ms ease-out;
  --transition-slow: 400ms ease-out;
}

/* 2. Tools - Mixins and functions (handled via CSS custom properties) */

/* 3. Generic - Reset and normalize */
*,
*::before,
*::after {
  box-sizing: border-box;
}

/* 4. Elements - Base element styles */
body {
  font-family: system-ui, -apple-system, sans-serif;
  line-height: 1.6;
  color: var(--color-text-primary);
  background-color: var(--color-background);
}

/* 5. Objects - Layout patterns */
.container {
  max-width: 1200px;
  margin: 0 auto;
  padding: 0 var(--spacing-md);
}

/* 6. Components - UI components */
.timeline-container {
  display: grid;
  grid-template-columns: repeat(2, 1fr);
  gap: var(--spacing-lg);
  margin: var(--spacing-xl) 0;
}

/* 7. Utilities - Helper classes */
.sr-only {
  position: absolute;
  width: 1px;
  height: 1px;
  padding: 0;
  margin: -1px;
  overflow: hidden;
  clip: rect(0, 0, 0, 0);
  white-space: nowrap;
  border: 0;
}
```

**Design System Features:**

1. **Color System**
   ```css
   /* Semantic color palette with theme support */
   :root {
     --color-primary: #2196f3;
     --color-secondary: #00bcd4;
     --color-accent: #ffc107;
     --color-success: #4caf50;
     --color-error: #f44336;
     --color-text-primary: #212121;
     --color-text-secondary: #757575;
   }
   
   [data-theme="dark"] {
     --color-text-primary: #ffffff;
     --color-text-secondary: #b0b0b0;
     --color-background: #121212;
   }
   ```

2. **Spacing System**
   ```css
   /* Consistent spacing based on 8px grid */
   .p-xs { padding: var(--spacing-xs); }
   .p-sm { padding: var(--spacing-sm); }
   .p-md { padding: var(--spacing-md); }
   .p-lg { padding: var(--spacing-lg); }
   .p-xl { padding: var(--spacing-xl); }
   ```

3. **Animation System**
   ```css
   /* Consistent animations with performance optimization */
   @keyframes fadeIn {
     from { opacity: 0; transform: translateY(10px); }
     to { opacity: 1; transform: translateY(0); }
   }
   
   .animate-fade-in {
     animation: fadeIn var(--transition-normal) ease-out;
   }
   
   .animate-slide-in {
     animation: slideIn var(--transition-normal) ease-out;
   }
   ```

**Architecture Principles:**
- **ITCSS Methodology**: Inverted Triangle CSS for scalable architecture
- **Component Isolation**: Scoped styles prevent cascade conflicts
- **Design Tokens**: CSS custom properties for consistent theming
- **Utility-First**: Helper classes for rapid development
- **Performance First**: Minimal specificity and efficient selectors
- **Mobile-First**: Progressive enhancement for larger screens
- **Accessibility**: Screen reader support and focus management
- **Theme Support**: Light/dark mode with CSS custom properties

### 2. Security Middleware Stack

#### Rate Limiting (Rack::Attack)
```ruby
# config/rack_attack.rb
class Rack::Attack
  # Redis-backed rate limiting
  cache.store = Redis.new(url: ENV.fetch("REDIS_URL"))
  
  # Endpoint-specific throttling
  throttle("search/ip", limit: 60, period: 60) do |req|
    req.ip if req.path.start_with?("/api/actors/search")
  end
  
  throttle("compare/ip", limit: 30, period: 60) do |req|
    req.ip if req.path.start_with?("/api/actors/compare")
  end
end
```

**Security Features:**
- Redis persistence for distributed rate limiting
- Endpoint-specific limits based on computational cost
- IP-based throttling with development exemptions
- Custom error responses with retry headers

#### Outbound Request Throttling
```ruby
# lib/services/simple_request_throttler.rb
class SimpleRequestThrottler
  DEFAULT_MAX_REQUESTS = 30 # per window, below the TMDB limit of 40 per 10 seconds
  DEFAULT_WINDOW_SIZE  = 10 # seconds

  def throttle(priority: nil)
    # Waits (synchronously, no background threads) when the window is full,
    # then yields
  end
end
```

**Throttling Features:**
- Synchronous, in-process sliding window (no background threads)
- Limits logical TMDB requests per process; in-request retries are not counted separately, so it reduces but does not guarantee the upstream HTTP rate
- Priority helpers (`throttle_high_priority` etc.) for labelling only; they do not reorder requests
- Configurable via `ConfigurationPolicy` (`rate_limiting`) or constructor arguments

#### Input Validation Pipeline
```ruby
# lib/controllers/api_handlers.rb
class ApiHandlers
  def handle_actor_search
    query = sanitize_search_query(params[:q])
    field = sanitize_field_name(params[:field])
    
    return render_empty_suggestions(field) if query.nil? || query.empty?
    search_actors(query, field)
  end
  
  private
  
  def sanitize_search_query(query)
    return nil if query.nil?
    sanitized = query.to_s.strip
    return nil if sanitized.empty? || sanitized.length > 100
    sanitized.gsub(/[^\p{L}\p{N}\s'\-\.]/, "").strip
  end
end
```

**Validation Strategy:**
- Early validation at controller entry points
- Unicode-aware character filtering
- Length and format restrictions
- Fail-fast error handling

### 3. Application Layer

#### Controller Architecture
```ruby
# lib/controllers/api_controller.rb
module APIController
  module ClassMethods
    def api_routes
      namespace "/api" do
        before { configure_cors_headers }
        
        options "*" do
          response.headers["Access-Control-Allow-Methods"] = "GET, OPTIONS"
          response.headers["Access-Control-Allow-Headers"] = "Content-Type, Accept"
          200
        end
        
        get "/actors/search" { ApiHandlers.new(self).handle_actor_search }
        get "/actors/:id/movies" { ApiHandlers.new(self).handle_actor_movies }
        get "/actors/compare" { ApiHandlers.new(self).handle_actor_comparison }
      end
    end
  end
end
```

**Design Patterns:**
- Module-based controller organization
- Dependency injection for handlers
- CORS preflight handling
- Centralized error handling

#### Health Check System
```ruby
# lib/controllers/health_controller.rb
module HealthController
  def health_check_endpoint
    get "/health/complete" do
      health_status = HealthHandler.new(self).comprehensive_check
      status health_status[:status] == "healthy" ? 200 : 503
      content_type :json
      health_status.to_json
    end
    
    get "/health/simple" do
      content_type :json
      { status: "ok" }.to_json
    end
  end
end
```

**Health Check Features:**
- Comprehensive dependency validation
- Simple endpoint for load balancers
- Redis connectivity verification
- TMDB API health validation

### 4. Service Layer

#### Resilient TMDB Client
```ruby
# lib/services/resilient_tmdb_client.rb
class ResilientTMDBClient
  CIRCUIT_BREAKER_THRESHOLD = 5
  CIRCUIT_BREAKER_TIMEOUT = 60
  
  TRANSIENT_ERRORS = [TMDBTimeoutError, TMDBServiceError, TMDBRateLimitError].freeze

  def initialize(api_key: nil, cache: nil, circuit_breaker: nil)
    @circuit_breaker = circuit_breaker || SimpleCircuitBreaker.new(
      failure_threshold: CIRCUIT_BREAKER_THRESHOLD,
      recovery_timeout: CIRCUIT_BREAKER_TIMEOUT,
      expected_errors: TRANSIENT_ERRORS
    )
  end

  def request(endpoint, params = {})
    @circuit_breaker.call do
      with_retries { make_http_request(endpoint, params) }
    end
  rescue SimpleCircuitBreaker::CircuitOpenError
    handle_circuit_open_error(endpoint) # raises TMDBServiceError
  end
end
```

**Resilience Patterns:**
- Circuit breaker for automatic failure detection
- Timeouts, 5xx and 429 responses count towards the breaker; 404 and 401 are definitive answers and do not
- Only 5xx and 429 responses are retried in-request; a timeout is not, because each attempt can hold a server thread for the full read timeout
- The breaker is thread-safe and lets a single probe request through when half-open
- Clients are shown a fixed message (`TMDBError#user_message`) and a 5xx/404 status (`#client_status`); upstream detail stays in the logs
- Read/write timeouts and network errors are mapped to `TMDBTimeoutError` / `TMDBServiceError`
- Exponential backoff retry mechanism
- When the circuit is open the client raises `TMDBServiceError`; it never returns fallback data
- `TMDBService` returns (and caches) an empty result only for "not found"; other failures propagate
- `CacheManager#fetch` does not swallow errors or re-run the block when it fails
- Performance monitoring and alerting

#### Caching Strategy
```ruby
# lib/services/tmdb_service.rb
class TMDBService
  def search_actors(query)
    cache_key = "actors:search:#{Digest::MD5.hexdigest(query.downcase)}"
    
    Cache.get(cache_key) || begin
      results = @client.request("search/person", query: query)
      processed = TMDBDataProcessor.process_actor_search_results(results)
      Cache.set(cache_key, processed, 1800) # 30 minutes
      processed
    end
  rescue StandardError => e
    StructuredLogger.error("Actor search failed", error: e.message, query: query)
    []
  end
end
```

**Caching Architecture:**
- Redis-backed persistent caching
- Intelligent cache key generation
- TTL optimization for different data types
- Automatic TTL cleanup with CacheCleaner service
- Cache warming and invalidation strategies

#### Timeline Processing
```ruby
# lib/services/timeline_builder.rb
class TimelineBuilder
  def build_timeline(actor1_movies, actor2_movies)
    start_time = Time.now
    
    all_years = extract_years(actor1_movies, actor2_movies)
    shared_movies = find_shared_movies(actor1_movies, actor2_movies)
    
    timeline = all_years.map do |year|
      build_year_data(year, actor1_movies, actor2_movies, shared_movies)
    end
    
    duration = (Time.now - start_time) * 1000
    StructuredLogger.info("Timeline built", duration_ms: duration, years: all_years.size)
    
    timeline
  end
end
```

**Performance Optimizations:**
- Efficient data structure usage
- Minimal memory allocation
- Performance monitoring integration
- Algorithmic complexity optimization

#### Request Throttler Service
`SimpleRequestThrottler` (`lib/services/simple_request_throttler.rb`) is injected into `TMDBService` and
limits outbound TMDB calls. Inbound per-client rate limiting is handled separately by Rack::Attack
(see Security Features above).

**Throttling Architecture:**
- Synchronous sliding window of request timestamps guarded by a mutex
- Blocks the caller until a slot frees up when the limit is reached
- `status` exposes the current request rate

#### Cache Cleaner Service
```ruby
# lib/services/cache_cleaner.rb
class CacheCleaner
  def initialize(cache: nil, cleanup_interval: 300, batch_size: 100)
    @cache = cache || Cache
    @cleanup_interval = cleanup_interval
    @batch_size = batch_size
    @running = false
    @thread = nil
  end
  
  def start
    @running = true
    @thread = Thread.new do
      run_cleanup_loop
    end
  end
  
  def cleanup_now
    cache_instance = @cache.initialize_cache
    if cache_instance.respond_to?(:cleanup_expired)
      result = cache_instance.cleanup_expired(@batch_size)
      @last_cleanup = Time.now
      result
    end
  end
end
```

**Cache Cleanup Features:**
- Background thread for automatic TTL cleanup
- Configurable cleanup interval (default 5 minutes)
- Batch processing to prevent performance impact
- Works with MemoryCache (automatic cleanup for Redis)
- Thread-safe operation with mutex protection
- Graceful shutdown support

### 5. Infrastructure Layer

#### Redis Cache Architecture
```ruby
# lib/config/cache.rb
class Cache
  class RedisCache
    def initialize
      pool_size = ENV.fetch("REDIS_POOL_SIZE", "10").to_i
      pool_timeout = ENV.fetch("REDIS_POOL_TIMEOUT", "5").to_i
      
      @pool = ConnectionPool.new(size: pool_size, timeout: pool_timeout) do
        Redis.new(
          url: ENV.fetch("REDIS_URL", "redis://localhost:6379"),
          reconnect_attempts: 3,
          connect_timeout: 3,
          read_timeout: 3,
          write_timeout: 3,
          tcp_keepalive: 60
        )
      end
    end
    
    def get(key)
      @pool.with do |redis|
        data = redis.get(cache_key(key))
        return nil unless data
        
        entry = JSON.parse(data, symbolize_names: true)
        return nil if entry[:expires_at] < Time.now.to_f
        
        entry[:value]
      end
    rescue Redis::BaseError, JSON::ParserError => e
      StructuredLogger.error("Cache Get Error", error: e.message, key: key)
      nil
    end
  end
end
```

**Infrastructure Features:**
- Connection pooling for scalability
- Automatic failover and reconnection
- Environment-based configuration
- Comprehensive error handling

#### Structured Logging
```ruby
# lib/config/logger.rb
class StructuredLogger
  def self.info(message, context = {})
    log_entry = {
      level: "INFO",
      message: message,
      timestamp: Time.now.iso8601,
      environment: ENV.fetch("RACK_ENV", "development")
    }.merge(context)
    
    STDOUT.puts log_entry.to_json
  end
end
```

**Logging Strategy:**
- JSON-structured logs for machine parsing
- Contextual information inclusion
- Performance metrics integration
- Error tracking correlation

## 🔄 Data Flow Architecture

### Request Processing Pipeline

1. **Request Reception**
   ```
   Client Request → Rack::Attack (Rate Limiting) → Rack::SSL (HTTPS)
   ```

2. **Security Processing**
   ```
   HTTPS Check → CORS Validation → Input Sanitization → Authorization
   ```

3. **Business Logic**
   ```
   Controller → Handler → Service → External API → Cache
   ```

4. **Response Generation**
   ```
   Data Processing → Template Rendering → Security Headers → Client Response
   ```

### Caching Flow
```
Request → Cache Check → [HIT: Return Cached] / [MISS: API Call → Process → Cache → Return]
```

**Cache Strategy:**
- Read-through caching for API responses
- Write-behind for performance optimization
- TTL-based expiration management
- Cache warming for popular queries

### Error Flow
```
Error Occurrence → Circuit Breaker Check → Typed Error Raised → Logging → Error Page (real status code)
```

**Error Handling:**
- Failures propagate as typed errors instead of being masked with fallback data
- Error pages return their real HTTP status codes
- User-friendly error messages
- Comprehensive error logging
- Real-time monitoring integration

## 🏛️ Design Patterns

### 1. Circuit Breaker Pattern
```ruby
@circuit_breaker.call do
  execute_api_request
end
rescue SimpleCircuitBreaker::CircuitOpenError
  raise TMDBServiceError, "TMDB is temporarily unavailable"
end
```

**Benefits:**
- Prevents cascade failures
- Automatic failure detection
- Fast, explicit failure while TMDB is down
- System recovery assistance

### 2. Repository Pattern
```ruby
class TMDBService
  def initialize(client = ResilientTMDBClient.new(ENV['TMDB_API_KEY']))
    @client = client
  end
  
  def search_actors(query)
    # Abstracted data access logic
  end
end
```

**Advantages:**
- Testability improvement
- Dependency injection support
- Data source abstraction
- Interface consistency

### 3. Factory Pattern
```ruby
class Cache
  def self.initialize_cache
    @initialize_cache ||= if production?
                            RedisCache.new
                          else
                            MemoryCache.new
                          end
  end
end
```

**Use Cases:**
- Environment-based implementation selection
- Configuration-driven object creation
- Testing flexibility
- Runtime adaptation

### 4. Middleware Pattern
```ruby
# app.rb - Middleware stack
use Rack::Attack
use Rack::Deflater
use Rack::SSL
use Rack::Protection
use RequestLogger
use Sentry::Rack::CaptureExceptions
```

**Benefits:**
- Cross-cutting concern separation
- Request/response processing pipeline
- Composable functionality
- Order-dependent behavior management

## 📊 Performance Architecture

### Caching Layers

1. **Application Level**
   - Redis-backed API response caching
   - Connection pooling optimization
   - TTL-based cache invalidation

2. **HTTP Level**
   - Browser caching with appropriate headers
   - CDN integration readiness
   - Gzip compression

3. **Database Level**
   - Redis connection pooling
   - Query optimization
   - Connection keep-alive

### Performance Monitoring
```ruby
# lib/middleware/performance_headers.rb
class PerformanceHeaders
  def call(env)
    start_time = Time.now
    status, headers, response = @app.call(env)
    
    duration = ((Time.now - start_time) * 1000).round(2)
    headers["X-Response-Time"] = "#{duration}ms"
    
    [status, headers, response]
  end
end
```

**Metrics Tracked:**
- Response time per request
- Cache hit/miss ratios
- Circuit breaker status
- Error rates and patterns

## 🔧 Configuration Management

### Environment-Based Configuration
```ruby
# lib/config/configuration.rb
class Configuration
  def self.validate_required_env_vars
    required_vars = %w[TMDB_API_KEY]
    required_vars.each do |var|
      raise "Missing required environment variable: #{var}" unless ENV[var]
    end
  end
end
```

**Configuration Strategy:**
- Environment variable validation
- Default value management
- Type conversion and validation
- Runtime configuration updates

### Policy-Based Configuration System
```ruby
# lib/config/configuration_policy.rb
class ConfigurationPolicy
  POLICIES = {
    # Required configurations
    tmdb_api_key: {
      env_var: "TMDB_API_KEY",
      type: :string,
      required: true,
      validation: ->(v) { v && !v.strip.empty? }
    },
    # Optional with defaults
    redis_pool_size: {
      env_var: "REDIS_POOL_SIZE",
      type: :integer,
      default: 15,
      validation: ->(v) { v > 0 && v <= 100 }
    }
  }.freeze

  def self.get(key)
    policy = POLICIES[key]
    ConfigurationValidator.validate_and_fetch(policy)
  end
end

# lib/config/configuration_validator.rb
class ConfigurationValidator
  def self.validate_and_fetch(policy)
    value = ENV[policy[:env_var]]
    
    # Check required
    if policy[:required] && value.nil?
      raise ConfigurationError, "Missing required: #{policy[:env_var]}"
    end
    
    # Apply default
    value ||= policy[:default]
    
    # Type conversion
    value = convert_type(value, policy[:type])
    
    # Validate
    if policy[:validation] && !policy[:validation].call(value)
      raise ConfigurationError, "Invalid value for #{policy[:env_var]}"
    end
    
    value
  end
end
```

**Configuration Features:**
- Policy-based validation rules
- Type checking and conversion
- Default value management
- Custom validation functions
- Centralized configuration definitions
- Runtime validation with clear error messages

### Deployment Configuration
```yaml
# config/deploy.yml (Kamal)
service: costar
servers:
  web:
    hosts:
      - <server>
    cmd: bundle exec puma -C config/puma.rb
env:
  clear:
    RACK_ENV: production
  secret:
    - TMDB_API_KEY
    - REDIS_URL
accessories:
  redis:
    image: redis:7.4-alpine
```

**Infrastructure as Code:**
- The app runs as a Docker container on a VPS, deployed with Kamal
- Redis runs as a Kamal accessory on the same private network
- Secrets come from Doppler at deploy time
- See [DEPLOYMENT.md](DEPLOYMENT.md) for the full process

## 🧪 Testing Architecture

### Test Structure
```
spec/
├── lib/                    # Unit tests
│   ├── services/          # Service layer tests
│   ├── config/            # Configuration tests
│   └── controllers/       # Controller tests
├── requests/              # Integration tests
│   └── api_spec.rb        # API endpoint tests
└── support/               # Test utilities
    ├── app.rb             # Test app configuration
    └── helpers/           # Test helper modules
```

### Testing Strategies

1. **Unit Testing**
   ```ruby
   RSpec.describe TMDBService do
     let(:service) { described_class.new(mock_client) }
     let(:mock_client) { instance_double(ResilientTMDBClient) }
     
     it "searches actors successfully" do
       allow(mock_client).to receive(:request).and_return(mock_response)
       result = service.search_actors("Leonardo")
       expect(result).to be_an(Array)
     end
   end
   ```

2. **Integration Testing**
   ```ruby
   RSpec.describe "API Endpoints", type: :request do
     it "returns actor suggestions" do
       mock_tmdb_actor_search("Leonardo", mock_results)
       get "/api/actors/search", { q: "Leonardo", field: "actor1" }
       
       expect(last_response.status).to eq(200)
       expect(last_response.body).to include("Leonardo DiCaprio")
     end
   end
   ```

**Testing Philosophy:**
- Test behavior, not implementation
- Mock external dependencies
- Integration tests for critical paths
- Performance testing for optimization

## 🚀 Deployment Architecture

### Container Strategy
```yaml
# Procfile
web: bundle exec puma -C config/puma.rb
```

**Deployment Features:**
- Process-based application management
- Environment-specific configuration
- Health check integration
- Graceful shutdown handling

### Scalability Considerations

1. **Horizontal Scaling**
   - Stateless application design
   - Redis-backed session storage
   - Load balancer compatibility

2. **Vertical Scaling**
   - Connection pooling optimization
   - Memory usage optimization
   - CPU-efficient algorithms

3. **Database Scaling**
   - Redis cluster support
   - Connection pool sizing
   - Cache distribution strategies

## 📈 Monitoring & Observability

### Health Check Architecture
```ruby
def comprehensive_check
  checks = {
    app: { status: "healthy", timestamp: Time.now.iso8601 },
    cache: cache_health_check,
    tmdb_api: tmdb_health_check
  }
  
  overall_status = checks.values.all? { |check| check[:status] == "healthy" } ? "healthy" : "degraded"
  
  {
    status: overall_status,
    checks: checks,
    timestamp: Time.now.iso8601
  }
end
```

**Monitoring Features:**
- Comprehensive dependency health checks
- Real-time status reporting
- Automated alerting integration
- Performance metric collection

### Error Tracking Integration
```ruby
# config/sentry.rb
Sentry.configure do |config|
  config.dsn = ENV["SENTRY_DSN"]
  config.environment = ENV.fetch("RACK_ENV", "development")
  config.traces_sample_rate = 0.1
  config.profiles_sample_rate = 0.1
end
```

**Observability Strategy:**
- Real-time error tracking
- Performance monitoring
- User experience tracking
- Business metric collection

---

**Architecture Version**: 2.0  
**Last Updated**: 2025-07-14  
**Status**: Production Ready ✅
