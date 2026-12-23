FROM ubuntu:22.04

# Avoid interactive prompts
ENV DEBIAN_FRONTEND=noninteractive

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    jq \
    sudo \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install IBM Cloud CLI via binary (more stable for CE builds)
RUN curl -L https://clis.cloud.ibm.com/install/linux -o install_ibmcloud.sh && \
    chmod +x install_ibmcloud.sh && \
    ./install_ibmcloud.sh && \
    rm install_ibmcloud.sh

# Install PowerVS Plugin
RUN ibmcloud plugin install power-iaas

# Copy the monitoring script
# Ensure this filename matches EXACTLY what is in your GitHub root
COPY pvs_grs_monitor_ce.sh /usr/local/bin/pvs_grs_monitor_ce.sh
RUN chmod +x /usr/local/bin/pvs_grs_monitor_ce.sh

# Set the entrypoint to the script
ENTRYPOINT ["/usr/local/bin/pvs_grs_monitor_ce.sh"]
