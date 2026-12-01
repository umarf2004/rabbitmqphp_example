<?php 
require_once(__DIR__ . "/rabbitMQLib.inc");

$client = new rabbitMQClient(__DIR__ . "/logging.local.ini", "logging");

while (($line = fgets(STDIN)) !== false) {
	$message = [
		"source" => gethostname(),
		"message" => $line
	];
	$client->publish($message);
}
