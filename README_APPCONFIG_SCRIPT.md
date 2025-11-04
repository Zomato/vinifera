# AWS AppConfig Fetcher Script

## Overview

`fetch_appconfig.sh` is a shell script that:
1. Retrieves AWS credentials from ECS task metadata endpoint
2. Tests the credentials by accessing AWS AppConfig
3. Extracts the `upstreams.resourceMap` key from the AppConfig configuration
4. Outputs the results to `output.md`

## Prerequisites

- **Environment**: Must be run inside an ECS task with task role permissions, OR have AWS credentials set in environment variables
- **AWS CLI**: Required for AppConfig API calls (`aws` command must be available)
- **IAM Permissions**: The task role or credentials must have permissions for:
  - `appconfig:GetConfiguration`
  - `appconfig:ListApplications`
  - `appconfigdata:StartConfigurationSession`
  - `appconfigdata:GetLatestConfiguration`

### Optional Tools

- `jq`: For better JSON parsing (script works without it but with reduced functionality)

## Usage

### Basic Usage

```bash
./fetch_appconfig.sh
```

### With Custom AppConfig Parameters

You can override the default AppConfig parameters using environment variables:

```bash
export APPCONFIG_APPLICATION_ID="your-app-name"
export APPCONFIG_ENVIRONMENT="production"
export APPCONFIG_CONFIGURATION_PROFILE="config"

./fetch_appconfig.sh
```

### Running in ECS Task

When running inside an ECS task, the script automatically:
- Detects the metadata endpoint (v4 or v3)
- Fetches credentials from the task role
- Extracts the AWS region from task metadata

```bash
# No additional configuration needed in ECS
./fetch_appconfig.sh
```

### Running Outside ECS (with AWS credentials)

If you're not in an ECS task, ensure AWS credentials are set:

```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_SESSION_TOKEN="your-session-token"  # Optional
export AWS_REGION="ap-south-1"

./fetch_appconfig.sh
```

## Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `APPCONFIG_APPLICATION_ID` | AppConfig application name/ID | `vinifera` |
| `APPCONFIG_ENVIRONMENT` | AppConfig environment | `production` |
| `APPCONFIG_CONFIGURATION_PROFILE` | AppConfig profile name | `config` |
| `AWS_REGION` | AWS region | `ap-south-1` (if not detected) |
| `ECS_CONTAINER_METADATA_URI_V4` | ECS metadata endpoint v4 | Auto-detected |
| `ECS_CONTAINER_METADATA_URI` | ECS metadata endpoint v3 | Auto-detected |

## Output

The script generates an `output.md` file containing:

- ✅ Status of the operation
- 🔑 Credentials information (source, region, masked access key)
- 📋 AppConfig details (application, environment, profile)
- 📊 Extracted `upstreams.resourceMap` content
- ⏰ Timestamp of execution

### Example Output Structure

```markdown
# AppConfig Fetch Results

## Status
✅ Successfully retrieved AppConfig configuration

## Credentials Information
- **Source**: task_metadata
- **AWS Region**: ap-south-1
- **Access Key**: AKIAIOSFOD...

## AppConfig Details
- **Application**: vinifera
- **Environment**: production
- **Configuration Profile**: config

## Upstreams Resource Map
```json
{
  "service1": "endpoint1",
  "service2": "endpoint2"
}
```

## Timestamp
2024-11-04 10:30:45 UTC
```

## Troubleshooting

### Error: "ECS Task Metadata endpoint not found"

- **Cause**: Not running in ECS task and no AWS credentials in environment
- **Solution**: Set AWS credentials as environment variables or run in ECS

### Error: "Failed to access AWS AppConfig"

- **Causes**:
  - Insufficient IAM permissions
  - AppConfig application/environment/profile doesn't exist
  - Incorrect AppConfig parameters
- **Solutions**:
  - Verify IAM role has required permissions
  - Check AppConfig parameters using AWS Console
  - Try listing applications: `aws appconfig list-applications`

### Error: "AWS CLI not found"

- **Cause**: AWS CLI is not installed
- **Solution**: Install AWS CLI v2:
  ```bash
  curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
  unzip awscliv2.zip
  sudo ./aws/install
  ```

### Warning: "upstreams.resourceMap not found in configuration"

- **Cause**: The AppConfig configuration doesn't contain the expected key
- **Solution**:
  - Check the output.md file for the full configuration preview
  - Verify the correct configuration profile is being used
  - Update the script to extract different keys if needed

## IAM Policy Example

Add this policy to your ECS task role:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "appconfig:GetConfiguration",
        "appconfig:ListApplications"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "appconfigdata:StartConfigurationSession",
        "appconfigdata:GetLatestConfiguration"
      ],
      "Resource": "*"
    }
  ]
}
```

## Script Features

- ✅ Automatic credential detection from ECS metadata
- ✅ Fallback to environment variables
- ✅ Colored console output for better readability
- ✅ Error handling and validation
- ✅ Support for both AppConfig API versions
- ✅ JSON parsing with or without `jq`
- ✅ Detailed output in markdown format
- ✅ Timestamp tracking

## Development

### Customizing the Script

To extract different keys from AppConfig, modify the extraction section:

```bash
# Change this line to extract different keys
RESOURCE_MAP=$(echo "$CONFIG_CONTENT" | jq -r '.your.custom.path // empty' 2>/dev/null)
```

### Testing Locally

Create a test configuration file:

```bash
# Create mock AppConfig response
cat > test_config.json << 'EOF'
{
  "upstreams": {
    "resourceMap": {
      "service1": "http://service1.local",
      "service2": "http://service2.local"
    }
  }
}
EOF

# Test parsing
jq '.upstreams.resourceMap' test_config.json
```

## License

This script is part of the Vinifera project. See LICENSE file for details.

## Support

For issues or questions, please contact the DevOps team or create an issue in the repository.
