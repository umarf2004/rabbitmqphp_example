<?php

require_once("rabbitMQLib.inc");

function saveLogs($payload){
	$logMessage = json_encode($payload) . PHP_EOL;
	$written = file_put_contents("distributed.log", $logMessage, FILE_APPEND | LOCK_EX);
	return $written !== false;
}

$server = new rabbitMQServer("logging.local.ini", "logging");
$server->process_requests("saveLogs");
