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

        if (class_exists(AMQPStreamConnection::class)) {
            return $this->publishWithPhpAmqpLib($payload, $config);
        }

        if (extension_loaded('amqp')) {
            return $this->publishWithPeclAmqp($payload, $config);
        }

        throw new RuntimeException('No AMQP client is available. Enable the PHP amqp extension or install php-amqplib/php-amqplib.');
    }

    private function publishWithPeclAmqp(string $payload, object $config): array
    {
        $conn = new AMQPConnection([
            'host' => (string) $config->host,
            'port' => (int) $config->port,
            'login' => (string) $config->username,
            'password' => (string) $config->password,
            'vhost' => (string) $config->vhost,
            'connect_timeout' => 3.0,
            'read_timeout' => 10.0,
            'write_timeout' => 10.0,
            'rpc_timeout' => 10.0,
            'heartbeat' => 5,
        ]);
        $conn->connect();

        try {
            $ch = new AMQPChannel($conn);

            $dlx = new AMQPExchange($ch);
            $dlx->setName('notify.dlx');
            $dlx->setType(AMQP_EX_TYPE_DIRECT);
            $dlx->setFlags(AMQP_DURABLE);
            $dlx->declareExchange();

            $dlq = new AMQPQueue($ch);
            $dlq->setName('notify.inbound.dlq');
            $dlq->setFlags(AMQP_DURABLE);
            $dlq->declareQueue();
            $dlq->bind('notify.dlx', 'notify.inbound');

            $queue = new AMQPQueue($ch);
            $queue->setName('notify.inbound');
            $queue->setFlags(AMQP_DURABLE);
            $queue->setArguments([
                'x-dead-letter-exchange' => 'notify.dlx',
                'x-dead-letter-routing-key' => 'notify.inbound',
            ]);
            $queue->declareQueue();

            $defaultExchange = new AMQPExchange($ch);
            $defaultExchange->setName('');
            $defaultExchange->publish($payload, 'notify.inbound', AMQP_NOPARAM, [
                'content_type' => 'application/json',
                'delivery_mode' => 2,
            ]);

            return $this->publishResult($payload);
        } finally {
            if ($conn->isConnected()) {
                $conn->disconnect();
            }
        }
    }

    private function publishWithPhpAmqpLib(string $payload, object $config): array
    {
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

            return $this->publishResult($payload);
        } finally {
            $conn->close();
        }
    }

    private function publishResult(string $payload): array
    {
        return [
            'bytes' => strlen($payload),
            'json' => $payload,
        ];
    }
}
