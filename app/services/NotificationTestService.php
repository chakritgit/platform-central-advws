<?php

declare(strict_types=1);

use PhpAmqpLib\Connection\AMQPStreamConnection;
use PhpAmqpLib\Message\AMQPMessage;
use PhpAmqpLib\Wire\AMQPTable;

class NotificationTestService
{
    public function publish(array $envelope, object $config): array
    {
        $payload = json_encode($envelope, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        if ($payload === false) {
            throw new InvalidArgumentException('Notification envelope cannot be encoded as JSON.');
        }

        $conn = new AMQPStreamConnection(
            (string) $config->host,
            (int) $config->port,
            (string) $config->username,
            (string) $config->password,
            (string) $config->vhost,
            connection_timeout: 3.0,
            read_write_timeout: 10.0,
            keepalive: true,
            heartbeat: 5
        );

        try {
            $ch = $conn->channel();

            $ch->exchange_declare('notify.dlx', 'direct', false, true, false);
            $ch->queue_declare('notify.inbound.dlq', false, true, false, false);
            $ch->queue_bind('notify.inbound.dlq', 'notify.dlx', 'notify.inbound');
            $ch->queue_declare('notify.inbound', false, true, false, false, false, new AMQPTable([
                'x-dead-letter-exchange' => 'notify.dlx',
                'x-dead-letter-routing-key' => 'notify.inbound',
            ]));

            $message = new AMQPMessage($payload, [
                'content_type' => 'application/json',
                'delivery_mode' => AMQPMessage::DELIVERY_MODE_PERSISTENT,
            ]);
            $ch->basic_publish($message, '', 'notify.inbound');
            $ch->close();

            return [
                'bytes' => strlen($payload),
                'json' => $payload,
            ];
        } finally {
            $conn->close();
        }
    }
}
