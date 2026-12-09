.PHONY: menu help list dev setup setup-dev setup-deploy test test-coverage test-rspec test-cucumber lint fix clean docker-build docker-run
.PHONY: deploy deploy-build deploy-logs deploy-restart deploy-rollback deploy-stop deploy-shell deploy-status deploy-env deploy-setup
.PHONY: redis-start redis-stop kamal-secrets-setup pre-commit security

.DEFAULT_GOAL := menu

# Colors
CYAN    := \033[36m
GREEN   := \033[32m
YELLOW  := \033[33m
RED     := \033[31m
DIM     := \033[2m
BOLD    := \033[1m
RESET   := \033[0m

# Interactive menu. Entries that change production ask for confirmation first.
menu:
	@printf "\n"
	@printf "$(BOLD)$(CYAN)╔══════════════════════════════════════════════════════════════╗$(RESET)\n"
	@printf "$(BOLD)$(CYAN)║                    CoStar - Command Menu                     ║$(RESET)\n"
	@printf "$(BOLD)$(CYAN)╚══════════════════════════════════════════════════════════════╝$(RESET)\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)=== Development ===$(RESET)\n"
	@printf "  $(YELLOW) 1)$(RESET)  make dev                  $(DIM)Start development server$(RESET)\n"
	@printf "  $(YELLOW) 2)$(RESET)  make redis-start          $(DIM)Start Redis (Docker)$(RESET)\n"
	@printf "  $(YELLOW) 3)$(RESET)  make redis-stop           $(DIM)Stop Redis$(RESET)\n"
	@printf "  $(YELLOW) 4)$(RESET)  make fix                  $(DIM)Auto-fix code style issues$(RESET)\n"
	@printf "  $(YELLOW) 5)$(RESET)  make clean                $(DIM)Remove temporary files$(RESET)\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)=== Testing ===$(RESET)\n"
	@printf "  $(YELLOW) 6)$(RESET)  make test                 $(DIM)Run all tests (RSpec + Cucumber)$(RESET)\n"
	@printf "  $(YELLOW) 7)$(RESET)  make test-rspec           $(DIM)Run RSpec tests only$(RESET)\n"
	@printf "  $(YELLOW) 8)$(RESET)  make test-cucumber        $(DIM)Run Cucumber tests only$(RESET)\n"
	@printf "  $(YELLOW) 9)$(RESET)  make test-coverage        $(DIM)Run tests with coverage report$(RESET)\n"
	@printf "  $(YELLOW)10)$(RESET)  make lint                 $(DIM)Check code style (RuboCop)$(RESET)\n"
	@printf "  $(YELLOW)11)$(RESET)  make security             $(DIM)Security scans (Brakeman + bundler-audit)$(RESET)\n"
	@printf "  $(YELLOW)12)$(RESET)  make pre-commit           $(DIM)Lint + tests + security$(RESET)\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)=== Build & Deploy ===$(RESET)\n"
	@printf "  $(YELLOW)13)$(RESET)  make docker-build         $(DIM)Build Docker image locally$(RESET)\n"
	@printf "  $(YELLOW)14)$(RESET)  make docker-run           $(DIM)Run Docker container locally$(RESET)\n"
	@printf "  $(YELLOW)15)$(RESET)  make deploy               $(DIM)Deploy to production$(RESET) $(RED)(asks first)$(RESET)\n"
	@printf "  $(YELLOW)16)$(RESET)  make deploy-build         $(DIM)Build and push image only$(RESET)\n"
	@printf "  $(YELLOW)17)$(RESET)  make deploy-status        $(DIM)Show deployment status$(RESET)\n"
	@printf "  $(YELLOW)18)$(RESET)  make deploy-logs          $(DIM)Stream production logs$(RESET)\n"
	@printf "  $(YELLOW)19)$(RESET)  make deploy-env           $(DIM)List production env variable names$(RESET)\n"
	@printf "  $(YELLOW)20)$(RESET)  make deploy-shell         $(DIM)Open shell in production container$(RESET)\n"
	@printf "  $(YELLOW)21)$(RESET)  make deploy-restart       $(DIM)Restart production containers$(RESET) $(RED)(asks first)$(RESET)\n"
	@printf "  $(YELLOW)22)$(RESET)  make deploy-rollback      $(DIM)Roll back to previous version$(RESET) $(RED)(asks first)$(RESET)\n"
	@printf "  $(YELLOW)23)$(RESET)  make deploy-stop          $(DIM)Stop production containers$(RESET) $(RED)(asks first)$(RESET)\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)=== Setup ===$(RESET)\n"
	@printf "  $(YELLOW)24)$(RESET)  make setup-dev            $(DIM)Set up dev environment$(RESET)\n"
	@printf "  $(YELLOW)25)$(RESET)  make setup-deploy         $(DIM)Set up deployment tools (Kamal, Doppler)$(RESET)\n"
	@printf "  $(YELLOW)26)$(RESET)  make setup                $(DIM)Full setup (dev + deploy)$(RESET)\n"
	@printf "  $(YELLOW)27)$(RESET)  make kamal-secrets-setup  $(DIM)Generate .kamal/secrets$(RESET)\n"
	@printf "  $(YELLOW)28)$(RESET)  make deploy-setup         $(DIM)Set up Kamal on a new server$(RESET) $(RED)(asks first)$(RESET)\n"
	@printf "\n"
	@read -p "  Enter choice: " choice; \
	confirm() { read -p "  This changes production. Type 'yes' to continue: " answer; [ "$$answer" = "yes" ] || { echo "  Cancelled."; exit 0; }; }; \
	case $$choice in \
		1) $(MAKE) dev ;; \
		2) $(MAKE) redis-start ;; \
		3) $(MAKE) redis-stop ;; \
		4) $(MAKE) fix ;; \
		5) $(MAKE) clean ;; \
		6) $(MAKE) test ;; \
		7) $(MAKE) test-rspec ;; \
		8) $(MAKE) test-cucumber ;; \
		9) $(MAKE) test-coverage ;; \
		10) $(MAKE) lint ;; \
		11) $(MAKE) security ;; \
		12) $(MAKE) pre-commit ;; \
		13) $(MAKE) docker-build ;; \
		14) $(MAKE) docker-run ;; \
		15) confirm; $(MAKE) deploy ;; \
		16) $(MAKE) deploy-build ;; \
		17) $(MAKE) deploy-status ;; \
		18) $(MAKE) deploy-logs ;; \
		19) $(MAKE) deploy-env ;; \
		20) $(MAKE) deploy-shell ;; \
		21) confirm; $(MAKE) deploy-restart ;; \
		22) confirm; $(MAKE) deploy-rollback ;; \
		23) confirm; $(MAKE) deploy-stop ;; \
		24) $(MAKE) setup-dev ;; \
		25) $(MAKE) setup-deploy ;; \
		26) $(MAKE) setup ;; \
		27) $(MAKE) kamal-secrets-setup ;; \
		28) confirm; $(MAKE) deploy-setup ;; \
		*) echo "Invalid choice" ;; \
	esac

help:
	@printf "\n"
	@printf "$(BOLD)Available commands:$(RESET)\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)Development$(RESET)\n"
	@printf "  $(CYAN)make dev                  $(RESET)Start development server\n"
	@printf "  $(CYAN)make redis-start          $(RESET)Start Redis (Docker)\n"
	@printf "  $(CYAN)make redis-stop           $(RESET)Stop Redis\n"
	@printf "  $(CYAN)make fix                  $(RESET)Auto-fix code style issues\n"
	@printf "  $(CYAN)make clean                $(RESET)Remove temporary files\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)Testing$(RESET)\n"
	@printf "  $(CYAN)make test                 $(RESET)Run all tests (RSpec + Cucumber)\n"
	@printf "  $(CYAN)make test-rspec           $(RESET)Run RSpec tests only\n"
	@printf "  $(CYAN)make test-cucumber        $(RESET)Run Cucumber tests only\n"
	@printf "  $(CYAN)make test-coverage        $(RESET)Run tests with coverage report\n"
	@printf "  $(CYAN)make lint                 $(RESET)Check code style (RuboCop)\n"
	@printf "  $(CYAN)make security             $(RESET)Security scans (Brakeman + bundler-audit)\n"
	@printf "  $(CYAN)make pre-commit           $(RESET)Lint + tests + security\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)Build & Deploy$(RESET)\n"
	@printf "  $(CYAN)make docker-build         $(RESET)Build Docker image locally\n"
	@printf "  $(CYAN)make docker-run           $(RESET)Run Docker container locally\n"
	@printf "  $(CYAN)make deploy               $(RESET)Deploy to production (FORCE=1 redeploys the live commit)\n"
	@printf "  $(CYAN)make deploy-build         $(RESET)Build and push image only\n"
	@printf "  $(CYAN)make deploy-status        $(RESET)Show deployment status\n"
	@printf "  $(CYAN)make deploy-logs          $(RESET)Stream production logs\n"
	@printf "  $(CYAN)make deploy-env           $(RESET)List production env variable names\n"
	@printf "  $(CYAN)make deploy-shell         $(RESET)Open shell in production container\n"
	@printf "  $(CYAN)make deploy-restart       $(RESET)Restart production containers\n"
	@printf "  $(CYAN)make deploy-rollback      $(RESET)Roll back to previous version\n"
	@printf "  $(CYAN)make deploy-stop          $(RESET)Stop production containers\n"
	@printf "\n"
	@printf "  $(BOLD)$(GREEN)Setup$(RESET)\n"
	@printf "  $(CYAN)make setup-dev            $(RESET)Set up dev environment\n"
	@printf "  $(CYAN)make setup-deploy         $(RESET)Set up deployment tools (Kamal, Doppler)\n"
	@printf "  $(CYAN)make setup                $(RESET)Full setup (dev + deploy)\n"
	@printf "  $(CYAN)make kamal-secrets-setup  $(RESET)Generate .kamal/secrets\n"
	@printf "  $(CYAN)make deploy-setup         $(RESET)Set up Kamal on a new server\n"
	@printf "\n"

list: help

# Setup development environment (Ruby dependencies only)
setup-dev:
	@echo "🚀 Setting up development environment..."
	@echo ""
	@echo "📋 Checking Ruby installation..."
	@if ! command -v ruby > /dev/null; then \
		echo "❌ Ruby not found. Please install Ruby first."; \
		echo "   On macOS: brew install ruby"; \
		echo "   On Ubuntu: sudo apt install ruby-full"; \
		exit 1; \
	fi
	@echo "✅ Ruby $$(ruby --version | awk '{print $$2}') found"
	@echo ""
	@echo "💎 Installing Bundler and dependencies..."
	@if ! command -v bundle > /dev/null; then \
		echo "Installing bundler..."; \
		gem install bundler; \
	fi
	bundle install
	@echo ""
	@echo "🪝 Installing git pre-commit hook..."
	@if [ -f .git-hooks/pre-commit ]; then \
		mkdir -p .git/hooks 2>/dev/null || mkdir -p ../.git/modules/costar/hooks; \
		if [ -d .git/hooks ]; then \
			cp .git-hooks/pre-commit .git/hooks/pre-commit; \
			chmod +x .git/hooks/pre-commit; \
		else \
			cp .git-hooks/pre-commit ../.git/modules/costar/hooks/pre-commit; \
			chmod +x ../.git/modules/costar/hooks/pre-commit; \
		fi; \
		echo "✅ Git pre-commit hook installed (runs lint + tests + security before commits)"; \
	else \
		echo "⚠️  Pre-commit hook script not found at .git-hooks/pre-commit"; \
	fi
	@echo ""
	@echo "🧪 Running tests to verify setup..."
	@$(MAKE) test
	@echo ""
	@echo "✅ Development environment setup complete!"
	@echo ""
	@echo "Next steps:"
	@echo "  1. Setup Doppler with dev config:"
	@echo "     doppler setup --project costar --config dev"
	@echo "  2. Copy .doppler.example to .doppler:"
	@echo "     cp .doppler.example .doppler"
	@echo "  3. Configure dev secrets in Doppler:"
	@echo "     doppler secrets set --project costar --config dev"
	@echo "  4. Run 'make redis-start' to start Redis (in separate terminal)"
	@echo "  5. Run 'make dev' to start the local development server"
	@echo "  6. Run 'make setup-deploy' to configure production deployment (separate step)"
	@echo ""
	@echo "ℹ️  Git pre-commit hook is now active - it will run 'make pre-commit' before each commit"
	@echo "ℹ️  Never set up prd config on dev machines - deployment uses explicit --config prd"

# Setup deployment environment (Kamal, Doppler)
setup-deploy:
	@echo "🚀 Setting up deployment environment..."
	@echo ""
	@echo "📋 Checking prerequisites..."
	@if ! command -v ruby > /dev/null; then \
		echo "❌ Ruby not found. Please install Ruby first."; \
		echo "   On macOS: brew install ruby"; \
		echo "   On Ubuntu: sudo apt install ruby-full"; \
		exit 1; \
	fi
	@echo "✅ Ruby $$(ruby --version | awk '{print $$2}') found"
	@if ! command -v docker > /dev/null; then \
		echo "❌ Docker not found. Please install Docker first."; \
		echo "   Visit: https://docs.docker.com/get-docker/"; \
		exit 1; \
	fi
	@echo "✅ Docker $$(docker --version | awk '{print $$3}' | tr -d ',') found"
	@if ! command -v doppler > /dev/null; then \
		echo "❌ Doppler CLI not found. Please install Doppler first."; \
		echo "   On macOS: brew install dopplerhq/cli/doppler"; \
		echo "   On Linux: curl -sLf https://cli.doppler.com/install.sh | sh"; \
		exit 1; \
	fi
	@echo "✅ Doppler CLI found"
	@echo ""
	@echo "💎 Installing deployment gems (Kamal)..."
	@if ! command -v bundle > /dev/null; then \
		echo "Installing bundler..."; \
		gem install bundler; \
	fi
	bundle install
	@echo "✅ Kamal $$(bundle exec kamal version 2>/dev/null || echo 'installed')"
	@echo ""
	@echo "🔐 Checking Doppler configuration..."
	@if ! doppler configure get project --plain 2>/dev/null | grep -q "costar"; then \
		echo "⚠️  Doppler not configured for deployment. You'll need to set up:"; \
		echo "   doppler setup --project costar --config prd"; \
	else \
		echo "✅ Doppler project: costar"; \
	fi
	@echo ""
	@echo "🔧 Generating .kamal/secrets file..."
	@$(MAKE) kamal-secrets-setup
	@echo ""
	@echo "✅ Deployment environment setup complete!"
	@echo ""
	@echo "Next steps (for authorized ops/CI-CD personnel ONLY):"
	@echo "  1. Setup production Doppler config:"
	@echo "     doppler setup --project costar --config prd"
	@echo "  2. Set production secrets in Doppler prd config:"
	@echo "     doppler secrets set --project costar --config prd"
	@echo "  3. Test VPS connection:"
	@echo "     ssh digitalocean-deploy"
	@echo "  4. Test deployment:"
	@echo "     make deploy-setup  # Setup Kamal (first time only)"
	@echo "  5. Deploy:"
	@echo "     make deploy"
	@echo ""
	@echo "ℹ️  IMPORTANT: Never set up prd config on developer machines"
	@echo "ℹ️  Dev machines: Use dev config from .doppler file"
	@echo "ℹ️  Deployment: .kamal/secrets fetches from Doppler costar/prd via adapter"

# Full setup (both dev and deploy)
setup: setup-dev setup-deploy

# Run all tests
test: test-rspec test-cucumber
	@echo "✅ All tests completed successfully!"

# Run RSpec tests only
test-rspec:
	@echo "🧪 Running RSpec test suite..."
	@echo "✅ Tests use mock environment - no secrets needed"
	bundle exec rspec --format progress spec/lib spec/requests spec/contracts spec/integration spec/performance spec/security spec/javascript spec/views spec/visual spec/compatibility spec/accessibility spec/stress

# Run Cucumber tests only
test-cucumber:
	@echo "🥒 Running Cucumber BDD tests..."
	@echo "✅ Testing with mocked API responses"
	bundle exec cucumber

# Run tests with coverage
test-coverage:
	@echo "🧪 Running tests with coverage..."
	bundle exec rspec --format progress spec/lib spec/requests spec/contracts spec/integration spec/performance spec/security spec/javascript spec/views spec/visual spec/compatibility spec/accessibility spec/stress
	@echo "Coverage report generated"

# Run development server
dev:
	@echo "💻 Starting development server..."
	@echo "🌐 Server will be available at: http://localhost:4567 (listens on all network interfaces)"
	@echo "Press Ctrl+C to stop the server"
	@echo ""
	@if command -v doppler > /dev/null; then \
		echo "🔐 Using Doppler dev config for secrets..."; \
		doppler run --project costar --config dev -- bundle exec puma -C config/puma.rb; \
	else \
		echo "⚠️  Doppler not found. Running without Doppler..."; \
		bundle exec puma -C config/puma.rb; \
	fi

# Lint code
lint:
	@echo "🔍 Checking code style..."
	bundle exec rubocop

# Auto-fix code style issues
fix:
	@echo "🔧 Auto-fixing code style issues..."
	bundle exec rubocop -a

# Run security scans
security:
	@echo "🔒 Running security scans..."
	bundle exec brakeman --force
	bundle exec bundle-audit check --update

# Run all pre-commit checks
pre-commit: lint test security
	@echo "✅ All checks passed!"

# Clean build artifacts
clean:
	@echo "🧹 Cleaning up temporary files..."
	rm -rf tmp/
	rm -rf coverage/
	rm -rf .bundle/vendor/
	rm -f .env
	@echo "✅ Cleanup complete!"

# Build Docker image
docker-build:
	@echo "🐳 Building Docker image..."
	docker build -t costar .

# Run Docker container
docker-run:
	@echo "🐳 Running Docker container..."
	docker run -it -p 4567:4567 --env-file .env costar

# Start Redis server
redis-start:
	@echo "🚀 Starting Redis server..."
	@if ! command -v docker > /dev/null 2>&1; then \
		echo "❌ Docker not found. Please install Docker first."; \
		exit 1; \
	fi
	@echo "📊 Redis logs will be shown below. Press Ctrl+C to stop."
	@echo ""
	docker compose up redis-test

# Stop Redis server
redis-stop:
	@echo "🛑 Stopping Redis server..."
	docker compose down
	@echo "✅ Redis stopped successfully!"

# Deploy to production via Kamal (secrets fetched by .kamal/secrets Doppler adapter).
# One shell command on purpose: an 'exit 0' on a recipe line of its own would only
# end that line, and the deployment would still run.
# The deploy script removes .kamal/secrets when it finishes, so it is regenerated here.
# The sub-make is called as plain 'make': a recipe that references the MAKE variable is
# executed even under 'make -n', which would turn a dry run into a real deployment.
# FORCE=1 redeploys the commit that is already live (for example after rotating a secret).
HEALTH_URL := https://costar.internetblacksmith.dev/health/simple
deploy:
	@LOCAL=$$(git rev-parse HEAD 2>/dev/null); \
	DEPLOYED=$$(curl -sf --max-time 10 $(HEALTH_URL) 2>/dev/null | jq -r '.version // empty' 2>/dev/null || true); \
	if [ -z "$(FORCE)" ] && [ "$$DEPLOYED" = "$$LOCAL" ]; then \
		echo "✅ Already deployed ($$(echo "$$LOCAL" | cut -c1-7)), skipping. Use FORCE=1 to redeploy."; \
		exit 0; \
	fi; \
	if ! git diff --quiet 2>/dev/null || ! git diff --cached --quiet 2>/dev/null; then \
		echo "⚠️  Uncommitted changes detected (Kamal deploys only committed code)"; \
	fi; \
	echo "🚀 Deploying to production..."; \
	make --no-print-directory kamal-secrets-setup && \
	if [ -f "./scripts/deploy.sh" ]; then \
		chmod +x ./scripts/deploy.sh && ./scripts/deploy.sh; \
	else \
		bundle exec kamal deploy; \
	fi

# Build and push Docker image only
deploy-build:
	@echo "🔨 Building and pushing Docker image..."
	bundle exec kamal build push

# Stream production logs
deploy-logs:
	bundle exec kamal app logs -f

# Restart production containers
deploy-restart:
	bundle exec kamal app boot

# Rollback to previous version
deploy-rollback:
	bundle exec kamal rollback

# Stop production containers
deploy-stop:
	bundle exec kamal app stop

# Open shell in production container
deploy-shell:
	bundle exec kamal app exec -i bash

# Show deployment status
deploy-status:
	bundle exec kamal details

# Show the names of the production environment variables (never their values)
deploy-env:
	bundle exec kamal app exec env | grep -E '^[A-Za-z_][A-Za-z0-9_]*=' | cut -d= -f1 | sort

# Setup Kamal on new server
deploy-setup:
	bundle exec kamal setup

# Generate .kamal/secrets file using Kamal's Doppler adapter
kamal-secrets-setup:
	@echo "📝 Generating .kamal/secrets file..."
	@mkdir -p .kamal
	@echo "# Fetch secrets from Doppler (costar/prd)" > .kamal/secrets
	@echo 'SECRETS=$$(kamal secrets fetch --adapter doppler --from costar/prd KAMAL_REGISTRY_PASSWORD TMDB_API_KEY REDIS_URL SENTRY_DSN SENTRY_ENVIRONMENT SESSION_SECRET POSTHOG_API_KEY)' >> .kamal/secrets
	@echo "" >> .kamal/secrets
	@echo 'KAMAL_REGISTRY_PASSWORD=$$(kamal secrets extract KAMAL_REGISTRY_PASSWORD $$SECRETS)' >> .kamal/secrets
	@echo 'TMDB_API_KEY=$$(kamal secrets extract TMDB_API_KEY $$SECRETS)' >> .kamal/secrets
	@echo 'REDIS_URL=$$(kamal secrets extract REDIS_URL $$SECRETS)' >> .kamal/secrets
	@echo 'SENTRY_DSN=$$(kamal secrets extract SENTRY_DSN $$SECRETS)' >> .kamal/secrets
	@echo 'SENTRY_ENVIRONMENT=$$(kamal secrets extract SENTRY_ENVIRONMENT $$SECRETS)' >> .kamal/secrets
	@echo 'SESSION_SECRET=$$(kamal secrets extract SESSION_SECRET $$SECRETS)' >> .kamal/secrets
	@echo 'POSTHOG_API_KEY=$$(kamal secrets extract POSTHOG_API_KEY $$SECRETS)' >> .kamal/secrets
	@echo "✅ .kamal/secrets file created successfully"
	@echo ""
	@echo "ℹ️  This file uses Kamal's Doppler adapter to fetch secrets directly."
	@echo "   No doppler run wrapper needed — just run 'make deploy'."
