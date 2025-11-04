# Usage Examples for get_github_app_id.sh

## Quick Start

```bash
# Run the script
./get_github_app_id.sh

# View the output
cat output.md
```

## Example Scenarios

### Scenario 1: Running in ECS Container

When the script runs inside an ECS container:

```bash
# The script automatically detects ECS environment
./get_github_app_id.sh
```

**Console Output:**
```
[INFO] === Starting GitHub App ID Extraction ===
[INFO]
[INFO] AWS CLI found: aws-cli/2.13.0 Python/3.11.4 Linux/5.10.0-1160.el7.x86_64
[INFO] jq found: jq-1.6
[INFO]
[INFO] Fetching AWS credentials from ECS task metadata...
[INFO] Using metadata URI: http://169.254.170.2/v4/task
[INFO] Successfully retrieved task metadata
[INFO] Task ARN: arn:aws:ecs:us-east-1:123456789012:task/cluster-name/abc123
[INFO] Cluster: arn:aws:ecs:us-east-1:123456789012:cluster/cluster-name
[INFO] Fetching credentials from: http://169.254.170.2/v4/credentials
[INFO] AWS credentials successfully retrieved from task metadata
[INFO] Access Key ID: ASIA1234567...
[INFO]
[INFO] Listing AWS AppConfig applications...
[INFO] Successfully retrieved AppConfig applications
[INFO] Searching for GitHub App ID in AppConfig...
[INFO] Found applications: 3
[INFO] Checking application: abc123
[INFO] Getting environments for application: abc123
[INFO] Getting configuration profiles for application: abc123
[INFO] Getting configuration from AppConfig...
[INFO]   Application: abc123
[INFO]   Environment: xyz789
[INFO]   Configuration Profile: config-profile-1
[INFO] Successfully retrieved configuration
[INFO] Extracting GitHub App ID from configuration...
[INFO] Found GitHub App ID: 123456
[INFO]
[INFO] === Writing Results to output.md ===
[INFO] ✅ GitHub App ID found: 123456
[INFO]
[INFO] === Execution Complete ===
[INFO] Results written to: output.md
```

### Scenario 2: Running Locally with AWS Credentials

```bash
# Set AWS credentials
export AWS_ACCESS_KEY_ID=AKIAIOSFODNN7EXAMPLE
export AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
export AWS_DEFAULT_REGION=us-east-1

# Run the script
./get_github_app_id.sh
```

**Console Output:**
```
[INFO] === Starting GitHub App ID Extraction ===
[INFO]
[INFO] AWS CLI found: aws-cli/2.13.0 Python/3.11.4 Darwin/21.6.0
[INFO] jq found: jq-1.6
[INFO]
[WARN] ECS_CONTAINER_METADATA_URI not found. Not running in ECS environment.
[INFO] Will use default AWS credentials from environment or IAM role.
[INFO] Using default AWS credentials
[INFO]
[INFO] Listing AWS AppConfig applications...
[INFO] Successfully retrieved AppConfig applications
[INFO] Searching for GitHub App ID in AppConfig...
[INFO] Found applications: 2
[INFO] Checking application: app-1
...
[INFO] Found GitHub App ID: 123456
```

### Scenario 3: Running Without jq

```bash
# The script falls back to grep-based parsing
./get_github_app_id.sh
```

**Console Output:**
```
[INFO] === Starting GitHub App ID Extraction ===
[INFO]
[INFO] AWS CLI found: aws-cli/1.18.0 Python/2.7.18 Linux/4.14.0
[WARN] jq is not installed. Will use grep-based parsing.
[WARN] Continuing without jq
[INFO]
[INFO] Fetching AWS credentials from ECS task metadata...
...
```

### Scenario 4: No AppConfig Applications Found

```bash
./get_github_app_id.sh
```

**Console Output:**
```
[INFO] === Starting GitHub App ID Extraction ===
[INFO]
[INFO] AWS CLI found: aws-cli/2.13.0 Python/3.11.4 Linux/5.10.0
[INFO] jq found: jq-1.6
[INFO]
[INFO] Listing AWS AppConfig applications...
[ERROR] No AppConfig applications found
[WARN] GitHub App ID not found
[INFO]
[INFO] === Writing Results to output.md ===
```

**Output file (output.md):**
```markdown
# GitHub App ID Extraction Report

## Execution Details
- **Date**: Mon Nov  4 06:30:00 UTC 2025
- **User**: ec2-user
- **Host**: ip-10-0-1-100

## AWS Environment
- **Region**: us-east-1
- **Account**: 123456789012

## Results

### ❌ GitHub App ID Not Found

**Status**: Unable to find GitHub App ID in any AppConfig configuration

**Possible reasons**:
- No AppConfig applications configured
- GitHub App ID not stored in AppConfig
- Insufficient permissions to access AppConfig
- Key name different from expected patterns

**Recommendations**:
1. Verify AppConfig applications exist: `aws appconfig list-applications`
2. Check IAM permissions for AppConfig access
3. Verify the key name used for GitHub App ID in your configuration
4. Check if GitHub App ID is stored in a different AWS service
```

### Scenario 5: Permissions Error

```bash
./get_github_app_id.sh
```

**Console Output:**
```
[INFO] === Starting GitHub App ID Extraction ===
[INFO]
[INFO] AWS CLI found: aws-cli/2.13.0 Python/3.11.4 Linux/5.10.0
[INFO]
[INFO] Listing AWS AppConfig applications...
[ERROR] Failed to list AppConfig applications
[ERROR] An error occurred (AccessDeniedException) when calling the ListApplications operation: User is not authorized to perform: appconfig:ListApplications
```

**Solution:**
Ensure the IAM role/user has the necessary permissions. Add the following policy:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "appconfig:ListApplications",
        "appconfig:ListEnvironments",
        "appconfig:ListConfigurationProfiles",
        "appconfig:GetConfiguration"
      ],
      "Resource": "*"
    }
  ]
}
```

## AppConfig Configuration Examples

### Example 1: Simple JSON Configuration

**AppConfig JSON:**
```json
{
  "github_app_id": "123456",
  "github_installation_id": "789012",
  "github_private_key_secret": "arn:aws:secretsmanager:us-east-1:123456789012:secret:github-key"
}
```

**Script will extract:** `123456`

### Example 2: Nested Configuration

**AppConfig JSON:**
```json
{
  "github": {
    "app_id": "123456",
    "appName": "my-github-app",
    "webhookSecret": "secret-value"
  }
}
```

**Script will extract:** `123456`

### Example 3: Mixed Case Keys

**AppConfig JSON:**
```json
{
  "githubAppId": "123456",
  "GitHubInstallationId": "789012"
}
```

**Script will extract:** `123456`

### Example 4: Environment Variables Format

**AppConfig JSON:**
```json
{
  "GITHUB_APP_ID": "123456",
  "GITHUB_CLIENT_ID": "Iv1.abc123",
  "GITHUB_WEBHOOK_SECRET": "secret"
}
```

**Script will extract:** `123456`

## Testing AppConfig Configuration

### Manually Test AppConfig Access

```bash
# List all applications
aws appconfig list-applications

# List environments for an application
aws appconfig list-environments --application-id <app-id>

# List configuration profiles
aws appconfig list-configuration-profiles --application-id <app-id>

# Get configuration
aws appconfig get-configuration \
  --application <app-id> \
  --environment <env-id> \
  --configuration <config-profile-id> \
  --client-id test-client \
  /tmp/config.json

# View the configuration
cat /tmp/config.json
```

## Integration Examples

### Docker Container

**Dockerfile:**
```dockerfile
FROM amazonlinux:2

# Install dependencies
RUN yum update -y && \
    yum install -y aws-cli jq curl

# Copy script
COPY get_github_app_id.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/get_github_app_id.sh

# Run script
CMD ["/usr/local/bin/get_github_app_id.sh"]
```

**Build and run:**
```bash
docker build -t github-app-id-extractor .
docker run --rm \
  -e AWS_ACCESS_KEY_ID=$AWS_ACCESS_KEY_ID \
  -e AWS_SECRET_ACCESS_KEY=$AWS_SECRET_ACCESS_KEY \
  -e AWS_DEFAULT_REGION=us-east-1 \
  github-app-id-extractor
```

### ECS Task Definition

```json
{
  "family": "github-app-id-extractor",
  "taskRoleArn": "arn:aws:iam::123456789012:role/ecsTaskRole",
  "executionRoleArn": "arn:aws:iam::123456789012:role/ecsExecutionRole",
  "containerDefinitions": [
    {
      "name": "extractor",
      "image": "amazonlinux:2",
      "command": [
        "/bin/bash",
        "-c",
        "yum install -y aws-cli jq && ./get_github_app_id.sh"
      ],
      "mountPoints": [
        {
          "sourceVolume": "script",
          "containerPath": "/scripts"
        }
      ],
      "workingDirectory": "/scripts",
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/github-app-id-extractor",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ],
  "volumes": [
    {
      "name": "script",
      "host": {
        "sourcePath": "/opt/scripts"
      }
    }
  ]
}
```

### Lambda Function

```python
import boto3
import subprocess
import json

def lambda_handler(event, context):
    # Run the shell script
    result = subprocess.run(
        ['/opt/get_github_app_id.sh'],
        capture_output=True,
        text=True
    )

    # Read the output file
    with open('/tmp/output.md', 'r') as f:
        output = f.read()

    return {
        'statusCode': 200,
        'body': json.dumps({
            'output': output,
            'stdout': result.stdout,
            'stderr': result.stderr
        })
    }
```

## Debugging Tips

### Enable Verbose Output

```bash
# Add debug output
set -x
./get_github_app_id.sh
```

### Test AWS Credentials

```bash
# Verify credentials work
aws sts get-caller-identity

# Test AppConfig access
aws appconfig list-applications
```

### Check ECS Metadata Endpoint

```bash
# Inside ECS container
curl $ECS_CONTAINER_METADATA_URI_V4/task

# Get credentials
curl http://169.254.170.2$AWS_CONTAINER_CREDENTIALS_RELATIVE_URI
```

### Manual Configuration Retrieval

```bash
# Get configuration manually
aws appconfig get-configuration \
  --application myapp \
  --environment production \
  --configuration github-config \
  --client-id manual-test \
  /tmp/config.json && cat /tmp/config.json | jq .
```

## Common Issues and Solutions

| Issue | Solution |
|-------|----------|
| AWS CLI not found | Install AWS CLI: `yum install aws-cli` or `apt-get install awscli` |
| Permission denied | Run `chmod +x get_github_app_id.sh` |
| Access denied to AppConfig | Add necessary IAM permissions |
| No GitHub App ID found | Check key name in AppConfig matches expected patterns |
| Timeout connecting to metadata | Ensure running in ECS environment or use local credentials |
| jq command not found | Install jq: `yum install jq` (script will fall back to grep) |

## Performance Considerations

- **Time Complexity**: O(n × m × p) where n = applications, m = environments, p = profiles
- **Network Calls**: One API call per application, environment, and profile combination
- **Typical Runtime**: 5-30 seconds depending on number of AppConfig resources
- **Optimization**: Script stops searching once GitHub App ID is found

## Security Best Practices

1. ✅ Never commit `output.md` to version control (already in .gitignore)
2. ✅ Use IAM roles instead of hardcoded credentials
3. ✅ Restrict AppConfig access to minimum required permissions
4. ✅ Rotate GitHub App credentials regularly
5. ✅ Use AWS Secrets Manager for sensitive data like private keys
6. ✅ Enable CloudTrail logging for AppConfig access
7. ✅ Use VPC endpoints for AppConfig in production

---

**Last Updated**: November 2025
**Maintained by**: Vinifera Team
