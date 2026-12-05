<?php

declare(strict_types=1);

use Phalcon\Cli\Task;

/**
 * Tenant link reconciliation — run nightly:
 *   php app/console.php sync reconcile
 *
 * Re-attempts every live tenant_system_links row (pending/failed/synced),
 * then reports remote tenant rows in each configured satellite database
 * that no link claims.
 */
class SyncTask extends Task
{
    public function mainAction(): void
    {
        $this->reconcileAction();
    }

    public function reconcileAction()
    {
        echo "Tenant link reconciliation...\n";

        /** @var TenantSyncService $sync */
        $sync = $this->di->get('tenantSyncService');
        $result = $sync->reconcileAll();

        echo "Synced: {$result['synced']}\n";
        echo "Failed: {$result['failed']}\n";
        echo "Metadata-only links: {$result['metadata']}\n";

        foreach ($result['errors'] as $error) {
            echo "  error: {$error}\n";
        }

        foreach ($result['orphans'] as $system => $keys) {
            echo "Orphan remote tenants in {$system}: " . implode(', ', $keys) . "\n";
        }
    }
}
