<?php

declare(strict_types=1);

require __DIR__ . '/../src/Client.php';

use Fonitas\License\Client;
use Fonitas\License\FonitasException;
use Fonitas\License\Status;
use Fonitas\License\Tier;

$lib = getenv('FONITAS_CORE_LIB');
if ($lib === false || $lib === '') {
    $lib = dirname(__DIR__, 3) . '/fonitas-license-core/target/debug/libfonitas_core.dylib';
}

$failed = 0;

function check(bool $ok, string $message): void
{
    global $failed;
    if ($ok) {
        fwrite(STDOUT, "ok  {$message}\n");
        return;
    }
    $failed++;
    fwrite(STDERR, "FAIL {$message}\n");
}

$expired = new FonitasException(Status::Expired);
check($expired->getMessage() === 'fonitas: lease expired', 'expired status message');
check(Tier::fromCode(99) === Tier::None, 'unknown tier fails closed');

$client = new Client($lib);
check($client->isValid() === false, 'invalid before init');
check($client->hasFeature('ssh_sync') === false, 'feature denied before init');
check($client->getTier() === Tier::None, 'tier none before init');

try {
    $client->init('', '');
    check(false, 'empty slug should throw');
} catch (FonitasException $e) {
    check($e->status === Status::InvalidArg, 'empty slug is invalid arg');
}

$client->init('fonitas_sdk_php_test', '');
check($client->isValid() === false, 'invalid without a lease');
check($client->getTier() === Tier::None, 'tier none without a lease');
check($client->hasFeature('pro_export') === false, 'feature denied without a lease');

try {
    $client->activate('');
    check(false, 'empty license code should throw');
} catch (FonitasException $e) {
    check($e->status === Status::InvalidArg, 'empty license code is invalid arg');
}

$client->deactivate();
check(true, 'deactivate without a lease');

exit($failed === 0 ? 0 : 1);
