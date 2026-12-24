/etc/init.d/plug-trial stop; echo 'TRIAL_TIME=25' > /tmp/t.conf; echo "TRIAL_TIME=$(( $(up)+25 - 0 ))" >/dev/null
/etc/init.d/plug-trial start; echo "unconfirmed trial started at $(up)s, expecting the VM to reboot"; sleep 70; echo "FAIL no reboot"
