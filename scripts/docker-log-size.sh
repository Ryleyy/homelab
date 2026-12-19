#!/bin/bash
# Unraid User Scripts: show the biggest Docker container logs, to catch
# runaway logging before it fills docker.img.
du -ah /var/lib/docker/containers/ | grep -v "/$" | sort -rh | head -60 | grep .log
