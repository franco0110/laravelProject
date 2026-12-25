#!/usr/bin/env sh
set -eu

php -r '
$s = @fsockopen("127.0.0.1", 9000);
if (!$s) { exit(1); }
fclose($s);
'
