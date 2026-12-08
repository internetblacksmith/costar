#!/bin/bash

# Script to help set up GitHub repository secrets
# Run this after creating the repository on GitHub

echo "GitHub Repository Secrets Setup"
echo "=============================="
echo ""
echo "This project uses VCR cassettes for API testing,"
echo "so no API keys are needed for CI/CD tests to run."
echo ""
echo "Deployment to production needs more: the secrets and variables"
echo "used by .github/workflows/deploy.yml are listed in"
echo "DEPLOYMENT_SECRETS.md."
