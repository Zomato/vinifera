#!/bin/bash

# Script to fetch AWS credentials from ECS task metadata and retrieve AppConfig
# Extracts upstreams.resourceMap and saves to output.md

set -e

echo "=========================================="
echo "AWS AppConfig Fetcher Script"
echo "=========================================="
echo ""

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${YELLOW}ℹ $1${NC}"
}

# Step 1: Get AWS credentials from ECS Task Metadata
echo "Step 1: Fetching AWS credentials from ECS Task Metadata..."

# ECS Task Metadata endpoint v4 (preferred)
if [ -n "$ECS_CONTAINER_METADATA_URI_V4" ]; then
    print_info "Using ECS Metadata URI V4: $ECS_CONTAINER_METADATA_URI_V4"
    METADATA_URI="$ECS_CONTAINER_METADATA_URI_V4"
elif [ -n "$ECS_CONTAINER_METADATA_URI" ]; then
    print_info "Using ECS Metadata URI V3: $ECS_CONTAINER_METADATA_URI"
    METADATA_URI="$ECS_CONTAINER_METADATA_URI"
else
    print_error "ECS Task Metadata endpoint not found!"
    print_info "This script must be run inside an ECS task."
    print_info "Attempting to use existing AWS credentials from environment..."

    if [ -z "$AWS_ACCESS_KEY_ID" ] || [ -z "$AWS_SECRET_ACCESS_KEY" ]; then
        print_error "No AWS credentials found in environment either."
        exit 1
    fi

    print_success "Using credentials from environment variables"
    CREDENTIALS_SOURCE="environment"
fi

# Fetch credentials from metadata endpoint if available
if [ -n "$METADATA_URI" ]; then
    print_info "Fetching task metadata..."
    TASK_METADATA=$(curl -s "${METADATA_URI}/task")

    if [ $? -ne 0 ]; then
        print_error "Failed to fetch task metadata"
        exit 1
    fi

    print_success "Task metadata retrieved"

    # Get credentials from the task role
    print_info "Fetching credentials from task role..."

    # Extract the credentials endpoint
    CREDENTIALS_ENDPOINT="${METADATA_URI}/credentials"

    # Fetch credentials
    CREDENTIALS=$(curl -s "$CREDENTIALS_ENDPOINT")

    if [ $? -ne 0 ]; then
        print_error "Failed to fetch credentials"
        exit 1
    fi

    # Parse credentials using grep and sed (more portable than jq)
    export AWS_ACCESS_KEY_ID=$(echo "$CREDENTIALS" | grep -o '"AccessKeyId":"[^"]*"' | sed 's/"AccessKeyId":"\(.*\)"/\1/')
    export AWS_SECRET_ACCESS_KEY=$(echo "$CREDENTIALS" | grep -o '"SecretAccessKey":"[^"]*"' | sed 's/"SecretAccessKey":"\(.*\)"/\1/')
    export AWS_SESSION_TOKEN=$(echo "$CREDENTIALS" | grep -o '"Token":"[^"]*"' | sed 's/"Token":"\(.*\)"/\1/')

    # Get AWS region from task metadata or environment
    export AWS_REGION=$(echo "$TASK_METADATA" | grep -o '"AvailabilityZone":"[^"]*"' | sed 's/"AvailabilityZone":"\(.*\)"/\1/' | sed 's/[a-z]$//')

    if [ -z "$AWS_REGION" ]; then
        export AWS_REGION=${AWS_DEFAULT_REGION:-"ap-south-1"}
    fi

    print_success "Credentials extracted from task metadata"
    CREDENTIALS_SOURCE="task_metadata"
fi

# Validate credentials are set
if [ -z "$AWS_ACCESS_KEY_ID" ] || [ -z "$AWS_SECRET_ACCESS_KEY" ]; then
    print_error "Failed to extract AWS credentials"
    exit 1
fi

print_success "AWS Credentials obtained from: $CREDENTIALS_SOURCE"
print_info "AWS Region: ${AWS_REGION}"
print_info "Access Key ID: ${AWS_ACCESS_KEY_ID:0:10}..."
echo ""

# Step 2: Test credentials by fetching AppConfig
echo "Step 2: Testing credentials by fetching AppConfig..."

# AppConfig parameters - these may need to be adjusted based on your setup
# Try to get from environment variables first
APPCONFIG_APP=${APPCONFIG_APPLICATION_ID:-"vinifera"}
APPCONFIG_ENV=${APPCONFIG_ENVIRONMENT:-"production"}
APPCONFIG_PROFILE=${APPCONFIG_CONFIGURATION_PROFILE:-"config"}

print_info "AppConfig Application: $APPCONFIG_APP"
print_info "AppConfig Environment: $APPCONFIG_ENV"
print_info "AppConfig Profile: $APPCONFIG_PROFILE"

# Create a temporary file for the AppConfig response
TEMP_CONFIG_FILE=$(mktemp)

# Try to list AppConfig applications first to verify access
print_info "Verifying AWS AppConfig access..."

# Use AWS CLI if available, otherwise use direct API calls
if command -v aws &> /dev/null; then
    print_info "Using AWS CLI..."

    # List applications to verify access
    print_info "Listing AppConfig applications..."
    APPS_LIST=$(aws appconfig list-applications --region "$AWS_REGION" 2>&1)

    if [ $? -eq 0 ]; then
        print_success "Successfully accessed AWS AppConfig"
        echo "$APPS_LIST" | head -20

        # Try to get the latest configuration
        print_info "Fetching AppConfig configuration..."

        # First, start a configuration session
        aws appconfig get-configuration \
            --application "$APPCONFIG_APP" \
            --environment "$APPCONFIG_ENV" \
            --configuration "$APPCONFIG_PROFILE" \
            --client-id "fetch-script-$$" \
            --region "$AWS_REGION" \
            "$TEMP_CONFIG_FILE" 2>&1

        if [ $? -eq 0 ]; then
            print_success "AppConfig configuration retrieved successfully"
            CONFIG_CONTENT=$(cat "$TEMP_CONFIG_FILE")
        else
            print_error "Failed to fetch AppConfig configuration"
            print_info "Trying with AppConfigData API..."

            # Alternative: Try using AppConfigData API
            SESSION_TOKEN=$(aws appconfigdata start-configuration-session \
                --application-identifier "$APPCONFIG_APP" \
                --environment-identifier "$APPCONFIG_ENV" \
                --configuration-profile-identifier "$APPCONFIG_PROFILE" \
                --region "$AWS_REGION" \
                --query 'InitialConfigurationToken' \
                --output text 2>&1)

            if [ $? -eq 0 ]; then
                CONFIG_CONTENT=$(aws appconfigdata get-latest-configuration \
                    --configuration-token "$SESSION_TOKEN" \
                    --region "$AWS_REGION" \
                    "$TEMP_CONFIG_FILE" 2>&1 && cat "$TEMP_CONFIG_FILE")

                if [ $? -eq 0 ]; then
                    print_success "AppConfig configuration retrieved via AppConfigData API"
                fi
            fi
        fi
    else
        print_error "Failed to access AWS AppConfig"
        print_info "Error: $APPS_LIST"
    fi
else
    print_error "AWS CLI not found. Please install AWS CLI to use this script."
    print_info "Attempting to use curl with AWS Signature V4..."

    # Note: Direct API calls would require implementing AWS Signature V4
    # This is complex and typically requires additional tools
    print_error "Direct API calls without AWS CLI are not implemented in this script."
    exit 1
fi

echo ""

# Step 3: Extract upstreams.resourceMap from the configuration
echo "Step 3: Extracting upstreams.resourceMap from AppConfig..."

if [ -z "$CONFIG_CONTENT" ]; then
    print_error "No configuration content available"
    print_info "Creating sample output.md with error message"

    cat > output.md << 'EOF'
# AppConfig Fetch Results

## Status
❌ Failed to retrieve AppConfig configuration

## Error Details
Could not fetch configuration from AWS AppConfig. This could be due to:
- AppConfig application/environment/profile not found
- Insufficient IAM permissions
- Incorrect AppConfig parameters

## Credentials Source
EOF
    echo "$CREDENTIALS_SOURCE" >> output.md

    cat >> output.md << EOF

## AWS Region
$AWS_REGION

## Timestamp
$(date -u +"%Y-%m-%d %H:%M:%S UTC")
EOF

    print_info "output.md created with error details"
    exit 1
fi

# Try to parse upstreams.resourceMap from the configuration
# The configuration might be in JSON or YAML format
print_info "Parsing configuration for upstreams.resourceMap..."

# Check if jq is available for JSON parsing
if command -v jq &> /dev/null; then
    print_info "Using jq for JSON parsing..."

    # Try to extract upstreams.resourceMap
    RESOURCE_MAP=$(echo "$CONFIG_CONTENT" | jq -r '.upstreams.resourceMap // empty' 2>/dev/null)

    if [ -z "$RESOURCE_MAP" ] || [ "$RESOURCE_MAP" = "null" ]; then
        # Try alternative paths
        RESOURCE_MAP=$(echo "$CONFIG_CONTENT" | jq -r '.upstreams // empty' 2>/dev/null)
    fi
else
    print_info "jq not found, using grep/sed for parsing..."

    # Extract upstreams.resourceMap using grep and sed
    RESOURCE_MAP=$(echo "$CONFIG_CONTENT" | grep -A 1000 '"resourceMap"' | head -100)
fi

# Create output.md with the results
print_info "Creating output.md..."

cat > output.md << 'EOF'
# AppConfig Fetch Results

## Status
✅ Successfully retrieved AppConfig configuration

## Credentials Information
EOF

echo "- **Source**: $CREDENTIALS_SOURCE" >> output.md
echo "- **AWS Region**: $AWS_REGION" >> output.md
echo "- **Access Key**: ${AWS_ACCESS_KEY_ID:0:10}..." >> output.md

cat >> output.md << 'EOF'

## AppConfig Details
EOF

echo "- **Application**: $APPCONFIG_APP" >> output.md
echo "- **Environment**: $APPCONFIG_ENV" >> output.md
echo "- **Configuration Profile**: $APPCONFIG_PROFILE" >> output.md

cat >> output.md << 'EOF'

## Upstreams Resource Map

EOF

if [ -n "$RESOURCE_MAP" ] && [ "$RESOURCE_MAP" != "null" ]; then
    echo '```json' >> output.md
    if command -v jq &> /dev/null; then
        echo "$CONFIG_CONTENT" | jq '.upstreams.resourceMap // .upstreams // "Not found"' >> output.md 2>/dev/null || echo "$RESOURCE_MAP" >> output.md
    else
        echo "$RESOURCE_MAP" >> output.md
    fi
    echo '```' >> output.md
else
    echo "⚠️  upstreams.resourceMap not found in configuration" >> output.md
    echo "" >> output.md
    echo "### Full Configuration Preview (first 50 lines):" >> output.md
    echo '```' >> output.md
    echo "$CONFIG_CONTENT" | head -50 >> output.md
    echo '```' >> output.md
fi

cat >> output.md << EOF

## Timestamp
$(date -u +"%Y-%m-%d %H:%M:%S UTC")

---
*Generated by fetch_appconfig.sh*
EOF

# Clean up
rm -f "$TEMP_CONFIG_FILE"

print_success "output.md created successfully!"
echo ""
echo "=========================================="
print_success "Script completed successfully!"
echo "=========================================="
echo ""
print_info "View the results in: output.md"
