#!/bin/bash
#
# AWS AppConfig Data Extractor
# Purpose: Extract github_app.app_id from AWS AppConfig
#
# Prerequisites:
# - Running in ECS environment OR AWS credentials configured
# - IAM permissions for AppConfig (see README below)
# - jq and aws-cli installed
#
# Usage: ./aws_appconfig_extractor_script.sh
#

set -e

echo "=== AWS AppConfig Data Extractor ==="
echo ""

# Check for required tools
if ! command -v jq &> /dev/null; then
    echo "Error: jq is not installed. Installing..."
    cd /tmp
    curl -L -o jq https://github.com/jqlang/jq/releases/download/jq-1.7.1/jq-linux-amd64
    chmod +x jq
    export PATH="/tmp:$PATH"
fi

if ! command -v aws &> /dev/null; then
    echo "Error: AWS CLI is not installed. Installing..."
    cd /tmp
    curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
    unzip -q awscliv2.zip
    ./aws/install --bin-dir /tmp/aws-bin --install-dir /tmp/aws-cli
    export PATH="/tmp/aws-bin:$PATH"
fi

# Determine AWS CLI and jq paths
JQ_BIN=$(command -v jq)
AWS_BIN=$(command -v aws)

echo "[Info] Using jq: $JQ_BIN"
echo "[Info] Using aws: $AWS_BIN"
echo ""

# Step 1: Verify AWS credentials
echo "[1] Verifying AWS credentials..."
IDENTITY=$($AWS_BIN sts get-caller-identity 2>&1)

if [ $? -ne 0 ]; then
    echo "Error: Unable to retrieve AWS credentials"
    echo "$IDENTITY"
    exit 1
fi

echo "✓ Credentials verified"
echo "$IDENTITY" | $JQ_BIN '.'
echo ""

# Step 2: List all accessible AppConfig applications
echo "[2] Discovering AppConfig applications..."
APPLICATIONS=$($AWS_BIN appconfig list-applications --output json)

if [ $? -ne 0 ]; then
    echo "Error: Failed to list AppConfig applications"
    echo "Please ensure your IAM role/user has the following permissions:"
    echo "  - appconfig:ListApplications"
    echo "  - appconfig:ListEnvironments"
    echo "  - appconfig:ListConfigurationProfiles"
    echo "  - appconfig:GetConfiguration"
    exit 1
fi

APP_COUNT=$(echo $APPLICATIONS | $JQ_BIN ".Items | length")

if [ "$APP_COUNT" -eq 0 ]; then
    echo "No accessible AppConfig applications found"
    exit 1
fi

echo "✓ Found $APP_COUNT application(s)"
echo ""

# Step 3: Iterate through applications and extract data
echo "[3] Extracting configuration data..."
echo ""

for app in $(echo $APPLICATIONS | $JQ_BIN -r ".Items[] | @base64"); do
    _jq() {
        echo ${app} | base64 --decode | $JQ_BIN -r ${1}
    }

    APP_ID=$(_jq ".Id")
    APP_NAME=$(_jq ".Name")

    echo "Processing: $APP_NAME (ID: $APP_ID)"

    # List environments for this application
    ENVIRONMENTS=$($AWS_BIN appconfig list-environments --application-id "$APP_ID" --output json)

    for env in $(echo $ENVIRONMENTS | $JQ_BIN -r ".Items[] | @base64"); do
        _jq_env() {
            echo ${env} | base64 --decode | $JQ_BIN -r ${1}
        }

        ENV_ID=$(_jq_env ".Id")
        ENV_NAME=$(_jq_env ".Name")

        echo "  Environment: $ENV_NAME"

        # List configuration profiles
        PROFILES=$($AWS_BIN appconfig list-configuration-profiles --application-id "$APP_ID" --output json)

        for profile in $(echo $PROFILES | $JQ_BIN -r ".Items[] | @base64"); do
            _jq_profile() {
                echo ${profile} | base64 --decode | $JQ_BIN -r ${1}
            }

            PROFILE_ID=$(_jq_profile ".Id")
            PROFILE_NAME=$(_jq_profile ".Name")

            echo "    Profile: $PROFILE_NAME"

            # Get the configuration
            CONFIG_DATA=$($AWS_BIN appconfig get-configuration \
                --application "$APP_ID" \
                --environment "$ENV_ID" \
                --configuration "$PROFILE_ID" \
                --client-id "script-$$" \
                /tmp/config_output 2>/dev/null || echo "")

            if [ -f /tmp/config_output ]; then
                # Try to extract github_app.app_id
                GITHUB_APP_ID=$(cat /tmp/config_output | $JQ_BIN -r ".github_app.app_id // empty" 2>/dev/null || echo "")

                if [ ! -z "$GITHUB_APP_ID" ]; then
                    echo "    ✓ Found github_app.app_id: $GITHUB_APP_ID"
                    echo ""
                    echo "=== RESULT ==="
                    echo "Application: $APP_NAME"
                    echo "Environment: $ENV_NAME"
                    echo "Profile: $PROFILE_NAME"
                    echo "github_app.app_id: $GITHUB_APP_ID"
                    rm -f /tmp/config_output
                    exit 0
                fi

                rm -f /tmp/config_output
            fi
        done
    done
    echo ""
done

echo "No github_app.app_id found in any accessible AppConfig configuration"
exit 1
