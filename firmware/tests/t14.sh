relay_set ON; within 30 "broker down: state still saved" 'grep -qx ON /etc/plug/relay.state'
relay_set OFF; within 30 "broker down: change saved too" 'grep -qx OFF /etc/plug/relay.state'
echo MQTTDOWN_DONE; sleep 1
