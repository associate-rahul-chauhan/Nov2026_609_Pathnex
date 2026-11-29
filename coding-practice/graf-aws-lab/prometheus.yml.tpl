# Prometheus is a monitoring tool that pulls (scrapes) metrics from targets over HTTP and stores them as time-series data for Grafana to chart.

# Settings that apply to all jobs.
global:
 
  scrape_interval: 20s  # How often Prometheus collects metrics from every target.

  evaluation_interval: 30s   # How often Prometheus checks its alerting/recording rules.

# List of jobs, each one is a group of targets to collect metrics from.
scrape_configs:

  - job_name: prometheus   # Job that monitors Prometheus itself.
    # Fixed (hard-coded) list of targets, no auto-discovery.
    static_configs:
      - targets:
          
          - localhost:9090 # Prometheus's own metrics endpoint, inside the same container.

  # Job that monitors the target EC2 VM.
  - job_name: target-node
    static_configs:
      - targets:
          # Private IP of the target VM (filled in by Terraform), port 9100 = node_exporter, which exposes CPU/memory/disk metrics.
          - ${target_private_ip}:9100
