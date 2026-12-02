#!/bin/bash
while true; do
  echo "$(date +"%Y-%m-%d %H:%M:%S") - Application activity log" >> /var/app/data/app.log
  sleep 30
done
