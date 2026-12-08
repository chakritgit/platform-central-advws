<?php

declare(strict_types=1);

/**
 * Typed failure raised for Zitadel Management API transport, HTTP, or
 * Zitadel error responses. CLI commands render this without swallowing it.
 */
class ZitadelApiException extends RuntimeException
{
    private ?int $httpStatus;
    private ?string $zitadelCode;
    private array $responseBody;

    public function __construct(
        string $message,
        ?int $httpStatus = null,
        ?string $zitadelCode = null,
        array $responseBody = [],
        ?Throwable $previous = null
    ) {
        parent::__construct($message, 0, $previous);
        $this->httpStatus = $httpStatus;
        $this->zitadelCode = $zitadelCode;
        $this->responseBody = $responseBody;
    }

    public function getHttpStatus(): ?int
    {
        return $this->httpStatus;
    }

    public function getZitadelCode(): ?string
    {
        return $this->zitadelCode;
    }

    public function getResponseBody(): array
    {
        return $this->responseBody;
    }
}
