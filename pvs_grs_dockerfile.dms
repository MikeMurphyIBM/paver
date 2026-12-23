FROM ubuntu:24.04

# Avoid interactive prompts during package installation
ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    jq \
    sudo \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install IBM Cloud CLI
RUN curl -sSL https://clis.cloud.ibm.com/install/ibmcloud | bash

# Install PowerVS Plugin
RUN ibmcloud plugin install power-iaas

# Copy the monitoring script
COPY pvs_grs_monitor_ce.sh /usr/local/bin/pvs_grs_monitor_ce.sh
RUN chmod +x /usr/local/bin/pvs_grs_monitor_ce.sh

# Set the entrypoint to the script
ENTRYPOINT ["/usr/local/bin/pvs_grs_monitor_ce.sh"]
