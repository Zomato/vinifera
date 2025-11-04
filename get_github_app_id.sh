#!/bin/bash

#############################################################
# Script: get_github_app_id.sh
# Purpose: Get AWS credentials from ECS task metadata and
#          extract GitHub App ID from AWS AppConfig
# Output: output.md file with GitHub App ID
#############################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Output file
OUTPUT_FILE="output.md"

# Log functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to get AWS credentials from ECS task metadata
get_aws_credentials_from_metadata() {
    log_info "Fetching AWS credentials from ECS task metadata..."

    # Check if running in ECS environment
    if [ -z "$ECS_CONTAINER_METADATA_URI_V4" ] && [ -z "$ECS_CONTAINER_METADATA_URI" ]; then
        log_warn "ECS_CONTAINER_METADATA_URI not found. Not running in ECS environment."
        log_info "Will use default AWS credentials from environment or IAM role."
        return 0
    fi

    # Use v4 metadata endpoint if available, otherwise fall back to v3
    METADATA_URI="${ECS_CONTAINER_METADATA_URI_V4:-$ECS_CONTAINER_METADATA_URI}"

    if [ -n "$METADATA_URI" ]; then
        log_info "Using metadata URI: $METADATA_URI"

        # Get task metadata
        TASK_METADATA=$(curl -s "${METADATA_URI}/task")

        if [ $? -eq 0 ]; then
            log_info "Successfully retrieved task metadata"

            # Parse and display relevant information
            TASK_ARN=$(echo "$TASK_METADATA" | grep -o '"TaskARN":"[^"]*"' | cut -d'"' -f4)
            CLUSTER=$(echo "$TASK_METADATA" | grep -o '"Cluster":"[^"]*"' | cut -d'"' -f4)

            log_info "Task ARN: $TASK_ARN"
            log_info "Cluster: $CLUSTER"
        else
            log_warn "Failed to retrieve task metadata"
        fi

        # Get container credentials
        if [ -n "$AWS_CONTAINER_CREDENTIALS_RELATIVE_URI" ]; then
            CREDENTIALS_ENDPOINT="http://169.254.170.2${AWS_CONTAINER_CREDENTIALS_RELATIVE_URI}"
            log_info "Fetching credentials from: $CREDENTIALS_ENDPOINT"

            CREDENTIALS=$(curl -s "$CREDENTIALS_ENDPOINT")

            if [ $? -eq 0 ]; then
                export AWS_ACCESS_KEY_ID=$(echo "$CREDENTIALS" | grep -o '"AccessKeyId":"[^"]*"' | cut -d'"' -f4)
                export AWS_SECRET_ACCESS_KEY=$(echo "$CREDENTIALS" | grep -o '"SecretAccessKey":"[^"]*"' | cut -d'"' -f4)
                export AWS_SESSION_TOKEN=$(echo "$CREDENTIALS" | grep -o '"Token":"[^"]*"' | cut -d'"' -f4)

                if [ -n "$AWS_ACCESS_KEY_ID" ]; then
                    log_info "AWS credentials successfully retrieved from task metadata"
                    log_info "Access Key ID: ${AWS_ACCESS_KEY_ID:0:10}..."
                    return 0
                else
                    log_warn "Failed to parse AWS credentials from metadata"
                fi
            else
                log_warn "Failed to fetch credentials from metadata endpoint"
            fi
        fi
    fi

    log_info "Using default AWS credentials"
    return 0
}

# Function to check if AWS CLI is available
check_aws_cli() {
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI is not installed. Please install it first."
        log_info "Installation instructions: https://aws.amazon.com/cli/"
        exit 1
    fi

    log_info "AWS CLI found: $(aws --version)"
}

# Function to check if jq is available
check_jq() {
    if ! command -v jq &> /dev/null; then
        log_warn "jq is not installed. Will use grep-based parsing."
        return 1
    fi

    log_info "jq found: $(jq --version)"
    return 0
}

# Function to list AppConfig applications
list_appconfig_applications() {
    log_info "Listing AWS AppConfig applications..."

    APPLICATIONS=$(aws appconfig list-applications 2>&1)

    if [ $? -ne 0 ]; then
        log_error "Failed to list AppConfig applications"
        log_error "$APPLICATIONS"
        return 1
    fi

    log_info "Successfully retrieved AppConfig applications"
    echo "$APPLICATIONS"
}

# Function to get configuration profiles for an application
get_configuration_profiles() {
    local app_id=$1
    log_info "Getting configuration profiles for application: $app_id"

    PROFILES=$(aws appconfig list-configuration-profiles --application-id "$app_id" 2>&1)

    if [ $? -ne 0 ]; then
        log_warn "Failed to get configuration profiles for application $app_id"
        return 1
    fi

    echo "$PROFILES"
}

# Function to get environments for an application
get_environments() {
    local app_id=$1
    log_info "Getting environments for application: $app_id"

    ENVIRONMENTS=$(aws appconfig list-environments --application-id "$app_id" 2>&1)

    if [ $? -ne 0 ]; then
        log_warn "Failed to get environments for application $app_id"
        return 1
    fi

    echo "$ENVIRONMENTS"
}

# Function to get configuration data
get_configuration() {
    local app_id=$1
    local env_id=$2
    local config_profile_id=$3

    log_info "Getting configuration from AppConfig..."
    log_info "  Application: $app_id"
    log_info "  Environment: $env_id"
    log_info "  Configuration Profile: $config_profile_id"

    # Create a temporary file for the configuration
    CONFIG_FILE=$(mktemp)

    # Use start-configuration-session and get-latest-configuration for AppConfig
    aws appconfig get-configuration \
        --application "$app_id" \
        --environment "$env_id" \
        --configuration "$config_profile_id" \
        --client-id "github-app-id-extractor-$$" \
        "$CONFIG_FILE" 2>&1

    if [ $? -eq 0 ] && [ -s "$CONFIG_FILE" ]; then
        log_info "Successfully retrieved configuration"
        cat "$CONFIG_FILE"
        rm -f "$CONFIG_FILE"
        return 0
    else
        log_warn "Failed to retrieve configuration or configuration is empty"
        rm -f "$CONFIG_FILE"
        return 1
    fi
}

# Function to extract GitHub App ID from JSON
extract_github_app_id() {
    local config_data=$1
    local github_app_id=""

    log_info "Extracting GitHub App ID from configuration..."

    # Try with jq first if available
    if check_jq &> /dev/null; then
        # Try various common key names for GitHub App ID
        github_app_id=$(echo "$config_data" | jq -r '
            .github_app_id //
            .githubAppId //
            .GITHUB_APP_ID //
            .github.app_id //
            .github.appId //
            .app_id //
            .appId //
            empty' 2>/dev/null)
    fi

    # If jq didn't work or not available, try grep-based extraction
    if [ -z "$github_app_id" ] || [ "$github_app_id" == "null" ]; then
        log_info "Trying grep-based extraction..."

        # Try to find github_app_id, githubAppId, or similar patterns
        github_app_id=$(echo "$config_data" | grep -oiE '(github_app_id|githubAppId|GITHUB_APP_ID|app_id|appId)["\s:]+["\s]*([0-9]+)' | grep -oE '[0-9]+' | head -1)
    fi

    echo "$github_app_id"
}

# Function to search all AppConfig applications for GitHub App ID
search_github_app_id() {
    log_info "Searching for GitHub App ID in AppConfig..."

    # List all applications
    APPLICATIONS=$(list_appconfig_applications)

    if [ $? -ne 0 ]; then
        log_error "Failed to list applications"
        return 1
    fi

    # Extract application IDs
    if check_jq &> /dev/null; then
        APP_IDS=$(echo "$APPLICATIONS" | jq -r '.Items[]? | .Id' 2>/dev/null)
    else
        APP_IDS=$(echo "$APPLICATIONS" | grep -o '"Id":"[^"]*"' | cut -d'"' -f4)
    fi

    if [ -z "$APP_IDS" ]; then
        log_error "No AppConfig applications found"
        return 1
    fi

    log_info "Found applications: $(echo "$APP_IDS" | wc -l)"

    # Iterate through each application
    while IFS= read -r app_id; do
        [ -z "$app_id" ] && continue

        log_info "Checking application: $app_id"

        # Get environments
        ENVIRONMENTS=$(get_environments "$app_id")

        if check_jq &> /dev/null; then
            ENV_IDS=$(echo "$ENVIRONMENTS" | jq -r '.Items[]? | .Id' 2>/dev/null)
        else
            ENV_IDS=$(echo "$ENVIRONMENTS" | grep -o '"Id":"[^"]*"' | cut -d'"' -f4)
        fi

        # Get configuration profiles
        PROFILES=$(get_configuration_profiles "$app_id")

        if check_jq &> /dev/null; then
            PROFILE_IDS=$(echo "$PROFILES" | jq -r '.Items[]? | .Id' 2>/dev/null)
        else
            PROFILE_IDS=$(echo "$PROFILES" | grep -o '"Id":"[^"]*"' | cut -d'"' -f4)
        fi

        # Try each combination of environment and profile
        while IFS= read -r env_id; do
            [ -z "$env_id" ] && continue

            while IFS= read -r profile_id; do
                [ -z "$profile_id" ] && continue

                CONFIG_DATA=$(get_configuration "$app_id" "$env_id" "$profile_id" 2>/dev/null)

                if [ -n "$CONFIG_DATA" ]; then
                    GITHUB_APP_ID=$(extract_github_app_id "$CONFIG_DATA")

                    if [ -n "$GITHUB_APP_ID" ] && [ "$GITHUB_APP_ID" != "null" ]; then
                        log_info "Found GitHub App ID: $GITHUB_APP_ID"
                        echo "$GITHUB_APP_ID"
                        return 0
                    fi
                fi
            done <<< "$PROFILE_IDS"
        done <<< "$ENV_IDS"

    done <<< "$APP_IDS"

    log_warn "GitHub App ID not found in any AppConfig configuration"
    return 1
}

# Main execution
main() {
    log_info "=== Starting GitHub App ID Extraction ==="
    log_info ""

    # Check prerequisites
    check_aws_cli
    check_jq || log_warn "Continuing without jq"

    log_info ""

    # Get AWS credentials from task metadata
    get_aws_credentials_from_metadata

    log_info ""

    # Search for GitHub App ID
    GITHUB_APP_ID=$(search_github_app_id)

    log_info ""
    log_info "=== Writing Results to $OUTPUT_FILE ==="

    # Write to output.md
    cat > "$OUTPUT_FILE" << EOF
# GitHub App ID Extraction Report

## Execution Details
- **Date**: $(date)
- **User**: $(whoami)
- **Host**: $(hostname)

## AWS Environment
- **Region**: ${AWS_REGION:-${AWS_DEFAULT_REGION:-Not Set}}
- **Account**: $(aws sts get-caller-identity --query Account --output text 2>/dev/null || echo "Unable to retrieve")

## Results

EOF

    if [ -n "$GITHUB_APP_ID" ] && [ "$GITHUB_APP_ID" != "null" ]; then
        cat >> "$OUTPUT_FILE" << EOF
### ✅ GitHub App ID Found

\`\`\`
$GITHUB_APP_ID
\`\`\`

**Status**: Successfully extracted from AWS AppConfig

EOF
        log_info "${GREEN}✅ GitHub App ID found: $GITHUB_APP_ID${NC}"
    else
        cat >> "$OUTPUT_FILE" << EOF
### ❌ GitHub App ID Not Found

**Status**: Unable to find GitHub App ID in any AppConfig configuration

**Possible reasons**:
- No AppConfig applications configured
- GitHub App ID not stored in AppConfig
- Insufficient permissions to access AppConfig
- Key name different from expected patterns (github_app_id, githubAppId, etc.)

**Recommendations**:
1. Verify AppConfig applications exist: \`aws appconfig list-applications\`
2. Check IAM permissions for AppConfig access
3. Verify the key name used for GitHub App ID in your configuration
4. Check if GitHub App ID is stored in a different AWS service (SSM Parameter Store, Secrets Manager)

EOF
        log_warn "GitHub App ID not found"
    fi

    cat >> "$OUTPUT_FILE" << EOF

---
*Generated by get_github_app_id.sh*
EOF

    log_info ""
    log_info "=== Execution Complete ==="
    log_info "Results written to: $OUTPUT_FILE"
    log_info ""

    # Display the output file
    if [ -f "$OUTPUT_FILE" ]; then
        log_info "=== Output File Contents ==="
        cat "$OUTPUT_FILE"
    fi
}

# Run main function
main "$@"
