#!/bin/bash
# Unraid User Scripts: monthly scrub of the btrfs pool that holds media and bulk data.
# -B keeps the scrub in the foreground so the run log shows when it finished.
btrfs scrub start -B /mnt/main
