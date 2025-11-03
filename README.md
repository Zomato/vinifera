# Vinifera - Monitor Internal Leaks on Github

#### Github Monitoring Tool :robot:

![Vinifera Logo](docs/img/vinifera.png "Vinifera Logo")

<hr>

We have been using Vinifera in production since Dec 2019 and has helped us prevent security incidents.
Vinifera started out as an internal project to ensure Security hygiene of our public contributions and monitor potential leaks on Github.
We believe this will help other companies to strengthen their security hygiene when it comes to public sources like Github.

![Stats](docs/img/stats.png "Production Stats")

## What is Vinifera?
Vinifera allows Companies/Organizations to monitor public assets to find references to internal code leaks and potential breaches.

Sometimes developers might leak internal code and credentials by accident. Vinifera aims to help companies detect those breaches in due time and respond to the incident.

## How does it work?

Vinifera monitors developers belonging to the organization, monitors and scans public contributions to look for potential violations and breach of internal/secret/proprietary code by looking for references defined.

* Vinifera works by syncing org users.
* For each user, all the public assets are registered (if not already tracked).
* Each asset (Repo, Gist) is then scanned for any differences.
* Each difference is then scanned, stored, and reported (if contains any leaks)

![Vinifera Workflow](docs/img/workflow.png "Vinifera Workflow")

## What does the name mean?

During the development and inception of the tool, the Security team consumed lots of grapes, so we named it after the fruit we love :)

Vinifera is inspired from the [Bionomial name of Grapes](https://en.wikipedia.org/wiki/Vitis_vinifera)

## Setup and Usage.

### Requirements
Vinifera requires the installation of the following tools:
1. PostgreSQL
2. Redis
3. Docker
4. Ruby (Install via rbenv/rvm )

### Setup

##### Github Access Token
To scan your organization members, Vinifera requires a token with the ability to read Organization members.



Generate a new token [https://github.com/settings/tokens/new](https://github.com/settings/tokens/new) with no special scope

You would want to use the token of an admin user (with no special scope), since the admin can list all users of an organization.

[https://docs.github.com/en/rest/reference/orgs#list-organization-members](https://docs.github.com/en/rest/reference/orgs#list-organization-members)

> If the authenticated user is also a member of this organization then both concealed and public members will be returned.


#### Docker

* Rename `.docker_env.example` to `.docker_env`

```bash
mv .docker_env.example .docker_env
```

* Update `.docker_env` with needed variables

```bash
GITHUB_ACCESS_TOKEN=<REDACTED>
VINIFERA_ORG_NAME=<Your_org_name>

RAILS_MAX_THREADS=60 # This also controls DB pool

RAILS_MASTER_KEY=<ADD_YOUR_MASTER_KEY_HERE>

# set the environment
RAILS_ENV=<development|production>

# set the following if RAILS_ENV is set to production
SECRET_KEY_BASE=<YOUR_SECRET_KEY> # min 32 bits key is allowed

# add slack incoming webhook URLs for respective slack channels
SLACK_UPDATES_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_TARGETS_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_USER_TRACKING_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_VINIFERA_VIOLATION_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_ERROR_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>

# By default fork and big fork scanning is disabled
VINIFERA_ENABLE_FORK_SCANNING=false
VINIFERA_ENABLE_BIG_FORK_SCANNING=false
```

* Build

```bash
docker-compose build
```
* Run

```bash
docker-compose up
```

* Re-building after any changes

```bash
docker-compose up --build
```

* Sync Github Org Users

```bash
docker exec -it vinifera_sidekiq bundle exec rake periodic_syncs:sync_github_users
```


<hr>

[Docker Compose Commands for Reference](https://docs.docker.com/compose/reference/)
<hr>

#### Manual

* Install required dependencies
```bash
cd <location_of_cloned_repo>
bundle install
```

* Setup DB and migrations
```bash
bundle exec rails db:create
bundle exec rails db:migrate
```

* Setup Environment Variables and Slack WebHook
Sample env file is available at `.example_env`
```bash
GITHUB_ACCESS_TOKEN=<REDACTED>
VINIFERA_ORG_NAME=<Your_org_name> # Name of org for which token was generated.

VINIFERA_DATABASE_HOST=<localhost>
VINIFERA_DATABASE_PASSWORD=<YOUR_PASSWORD>

RAILS_MAX_THREADS=60 # This also controls DB pool

RAILS_MASTER_KEY=<REDACTED>


SLACK_UPDATES_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_TARGETS_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_USER_TRACKING_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_VINIFERA_VIOLATION_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>
SLACK_ERROR_GROUP_URL=https://hooks.slack.com/services/<YOUR_CONFIG_HERE>



# Add this only if you are using Docker over TLS, recommended way, if, on the same host as vinifera, you may skip it

DOCKER_CLIENT_CERT_PATH=/home/deployer/.docker
DOCKER_HOST=tcp://<IP>:<PORT>

# By default fork and big fork scanning is disabled
VINIFERA_ENABLE_FORK_SCANNING=false
VINIFERA_ENABLE_BIG_FORK_SCANNING=false

REDIS_URL=redis://<REDIS_URI>
SIDEKIQ_REDIS_URL=redis://<REDIS_URI>

# For PagerDuty Integration
DEFAULT_PD_INTEGRATION_KEY=<xxxxxxxx>
ENABLE_PAGER_DUTY_TRIGGER=true
```

* Setup Cron Jobs
```bash
bundle exec whenever --update-crontab
```
* Setup your custom toml rules for Gitleaks. [For more info](https://github.com/zricethezav/gitleaks#rules-summary)
```toml
[[rules]]
# Insert your rules here
# description = "Internal References"
# regex = '''(?i)((.*)<COMPANY_INTERNAL_REFERENCES>(.*))'''
# tags = ["internal", "company","references"]
```

* Start Sidekiq
```bash
bundle exec sidekiq
```

##### Datadog

Additionally, to get the metrics on Datadog like in the above screenshot, you can use the DataDog agent - [https://docs.datadoghq.com/agent/](https://docs.datadoghq.com/agent/)


##### PagerDuty

To ensure the team never misses any violation, PagerDuty integration option is there:

![PagerDuty Incident](docs/img/pager_duty_incident.png "PagerDuty Incident")

For PagerDuty integration, following environment variable needs to be set to `true`

```bash
ENABLE_PAGER_DUTY_TRIGGER=true
```

Then create a new service and a integration key as described in following doc - https://support.pagerduty.com/docs/services-and-integrations#create-a-new-service

![PagerDuty Service](docs/img/pager_duty_service.png "PagerDuty Service")

```bash
DEFAULT_PD_INTEGRATION_KEY=<xxxxxxxx>
```

## Contributing

We are open to contributions/bug fixes/performance improvements to our project :)

## Donations

If you appreciate the tool we have built, feel free to contribute/donate to the projects on the top of which Vinifera was built :)

Vinifera is built on top of other open-source software:
1. [Rails](https://github.com/rails/rails) (Our Favourite Web Framework)
2. [Sidekiq](https://github.com/mperham/sidekiq) (Handles Job LifeCycle, Scheduling, and Retries)
3. [Gitleaks](https://github.com/zricethezav/gitleaks) (Gitleaks powers the code scanning via Docker Images)
4. [Docker](https://github.com/docker) (For running Scans in an isolated environment)
5. [Docker-api](https://github.com/swipely/docker-api) (Ruby Client to interact with Docker Remote API)
6. [Sidekiq Throttled ](https://github.com/sensortower/sidekiq-throttled) (For Throttling workers)
7. [Octokit](https://github.com/octokit/octokit.rb) (Ruby Toolkit for Github API)
8. [Whenever](https://github.com/javan/whenever) (Cron Jobs in Ruby)

.... (list will go on ..., you get the gist ;) )

You can also donate to [Feeding India](https://www.feedingindia.org/)

## Disclaimer

Neither Zomato nor the developers of this tool are responsible for any damage caused by this tool or usage of the same.
Use responsibly. Refer to [LICENSE](LICENSE) for more details.


## License

Vinifera is licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE) for the full license text.

## Repository File Structure

Below is a comprehensive listing of all files in the Vinifera repository:

```
.
├── Dockerfile
├── Gemfile
├── Gemfile.lock
├── LICENSE
├── README.md
├── Rakefile
├── app
│   ├── channels
│   │   └── application_cable
│   │       ├── channel.rb
│   │       └── connection.rb
│   ├── controllers
│   │   ├── application_controller.rb
│   │   └── concerns
│   ├── jobs
│   │   └── application_job.rb
│   ├── mailers
│   │   └── application_mailer.rb
│   ├── models
│   │   ├── application_record.rb
│   │   ├── concerns
│   │   ├── github_event_tracker.rb
│   │   ├── report.rb
│   │   ├── stray_report.rb
│   │   ├── target.rb
│   │   ├── target_monitor.rb
│   │   └── target_revision.rb
│   ├── services
│   │   ├── github_event_tracker_service.rb
│   │   ├── github_service
│   │   │   ├── commit
│   │   │   │   └── content_processor.rb
│   │   │   ├── gist
│   │   │   │   └── monitor.rb
│   │   │   ├── public_commit_processor.rb
│   │   │   ├── repo
│   │   │   │   ├── fork_repo_monitor.rb
│   │   │   │   ├── monitor.rb
│   │   │   │   ├── repo_branch_monitor.rb
│   │   │   │   └── source_repo_monitor.rb
│   │   │   └── user
│   │   │       └── monitor.rb
│   │   ├── model_metrics.rb
│   │   ├── report_service.rb
│   │   ├── scan_result_service
│   │   │   ├── code_scan_result_processor.rb
│   │   │   ├── file_scan_result_processor.rb
│   │   │   ├── scan_result_processor.rb
│   │   │   └── stray_code_scan_result_processor.rb
│   │   ├── sidekiq_metrics.rb
│   │   ├── target_revision_service.rb
│   │   └── target_service.rb
│   ├── transformers
│   │   ├── github_event_tracker_transformer.rb
│   │   ├── target_monitor_transformer.rb
│   │   └── target_transformer.rb
│   ├── views
│   │   └── layouts
│   │       ├── mailer.html.erb
│   │       └── mailer.text.erb
│   └── workers
│       ├── code_scanner_worker.rb
│       ├── commit_scanner_worker.rb
│       ├── notification_worker.rb
│       ├── pager_duty_notification_worker.rb
│       ├── stray_code_scanner_worker.rb
│       ├── target_monitor_install_worker.rb
│       ├── target_monitor_worker.rb
│       └── target_revision_monitor_worker.rb
├── bin
│   ├── bundle
│   ├── rails
│   ├── rake
│   ├── setup
│   └── spring
├── config
│   ├── application.rb
│   ├── boot.rb
│   ├── cable.yml
│   ├── database.yml
│   ├── environment.rb
│   ├── environments
│   │   ├── development.rb
│   │   ├── production.rb
│   │   └── test.rb
│   ├── gitleaks_rules.toml
│   ├── initializers
│   │   ├── application_controller_renderer.rb
│   │   ├── backtrace_silencers.rb
│   │   ├── cors.rb
│   │   ├── docker_init.rb
│   │   ├── filter_parameter_logging.rb
│   │   ├── inflections.rb
│   │   ├── mime_types.rb
│   │   ├── redis.rb
│   │   ├── sidekiq.rb
│   │   ├── statsd.rb
│   │   └── wrap_parameters.rb
│   ├── locales
│   │   └── en.yml
│   ├── puma.rb
│   ├── routes.rb
│   ├── schedule.rb
│   ├── sidekiq.yml
│   ├── spring.rb
│   └── storage.yml
├── config.ru
├── db
│   ├── migrate
│   │   ├── 20191231092431_create_targets.rb
│   │   ├── 20191231092728_create_target_monitors.rb
│   │   ├── 20191231093108_create_reports.rb
│   │   ├── 20200103072607_add_slug_to_target.rb
│   │   ├── 20200106101559_target_monitor_unique_monitor_id.rb
│   │   ├── 20200114121257_create_target_revisions.rb
│   │   ├── 20200803103732_create_github_event_trackers.rb
│   │   └── 20210111085126_create_stray_reports.rb
│   ├── schema.rb
│   └── seeds.rb
├── docker-compose.yml
├── docs
│   └── img
│       ├── pager_duty_incident.png
│       ├── pager_duty_service.png
│       ├── stats.png
│       ├── vinifera.png
│       └── workflow.png
├── lib
│   ├── code_scanner.rb
│   ├── data_dog_helper.rb
│   ├── github.rb
│   ├── pager_duty_client.rb
│   ├── slack_notifier.rb
│   ├── slack_webhook_api.rb
│   ├── tasks
│   │   ├── every_minute.rake
│   │   └── periodic_syncs.rake
│   └── utilities
│       ├── provider
│       │   ├── github_user_activity_syncer.rb
│       │   ├── github_user_gist_syncer.rb
│       │   ├── github_user_repo_syncer.rb
│       │   └── github_user_syncer.rb
│       └── target_monitor_installer.rb
├── log
├── public
│   └── robots.txt
├── sample-deploy.sh
├── sidekiq_docker_boot.sh
├── test
│   ├── channels
│   │   └── application_cable
│   │       └── connection_test.rb
│   ├── controllers
│   ├── fixtures
│   │   └── files
│   ├── integration
│   ├── mailers
│   ├── models
│   └── test_helper.rb
└── throttlers
    ├── base_throttler.rb
    ├── code_scan_throttler.rb
    └── target_monitor_throttler.rb
```
