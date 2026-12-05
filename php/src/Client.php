<?php

declare(strict_types=1);

namespace Fonitas\License;

enum Status: int
{
    case Ok = 0;
    case InvalidArg = -1;
    case CryptoFail = -2;
    case Expired = -3;
    case ClockRollback = -4;
    case MachineMismatch = -5;
    case Network = -6;
    case Storage = -7;
    case InternalPanic = -99;

    public function message(): string
    {
        return match ($this) {
            self::Ok => 'fonitas: ok',
            self::InvalidArg => 'fonitas: invalid argument',
            self::CryptoFail => 'fonitas: cryptographic verification failed',
            self::Expired => 'fonitas: lease expired',
            self::ClockRollback => 'fonitas: clock rollback detected',
            self::MachineMismatch => 'fonitas: machine fingerprint mismatch',
            self::Network => 'fonitas: network error',
            self::Storage => 'fonitas: secure storage error',
            self::InternalPanic => 'fonitas: internal panic',
        };
    }
}

enum Tier: int
{
    case None = 0;
    case Lite = 1;
    case Pro = 2;
    case Premium = 3;
    case Ultra = 4;

    public static function fromCode(int $code): self
    {
        return self::tryFrom($code) ?? self::None;
    }
}

final class FonitasException extends \RuntimeException
{
    public function __construct(public readonly Status $status)
    {
        parent::__construct($status->message(), $status->value);
    }
}

/**
 * Real PHP methods over the cdef symbols. FFI is final and does not declare
 * those symbols as methods, which is what the language server reports.
 */
final class Native
{
    private \FFI $ffi;

    public function __construct(string $libPath)
    {
        $this->ffi = \FFI::cdef(
            <<<'C'
            int fonitas_init(const char *app_slug, const char *storage_dir);
            int fonitas_activate(const char *license_code);
            int fonitas_refresh(void);
            bool fonitas_is_valid(void);
            int fonitas_get_tier(void);
            bool fonitas_has_feature(const char *feature_key);
            int fonitas_sync_jwks(void);
            int fonitas_deactivate(void);
            void fonitas_free_string(char *ptr);
            C,
            $libPath,
        );
    }

    public function init(string $appSlug, string $storageDir): int
    {
        return $this->call('fonitas_init', $appSlug, $storageDir);
    }

    public function activate(string $licenseCode): int
    {
        return $this->call('fonitas_activate', $licenseCode);
    }

    public function refresh(): int
    {
        return $this->call('fonitas_refresh');
    }

    public function isValid(): bool
    {
        return (bool) $this->call('fonitas_is_valid');
    }

    public function getTier(): int
    {
        return (int) $this->call('fonitas_get_tier');
    }

    public function hasFeature(string $featureKey): bool
    {
        return (bool) $this->call('fonitas_has_feature', $featureKey);
    }

    public function syncJwks(): int
    {
        return $this->call('fonitas_sync_jwks');
    }

    public function deactivate(): int
    {
        return $this->call('fonitas_deactivate');
    }

    private function call(string $symbol, mixed ...$args): mixed
    {
        return $this->ffi->{$symbol}(...$args);
    }
}

/**
 * Thin FFI wrapper around the process-wide libfonitas_core runtime.
 * A second init() replaces the native runtime for the whole process.
 */
final class Client
{
    private Native $native;

    public function __construct(string $libPath)
    {
        $this->native = new Native($libPath);
    }

    public function init(string $appSlug, string $storageDir): void
    {
        $this->check($this->native->init($appSlug, $storageDir));
    }

    public function activate(string $licenseCode): void
    {
        $this->check($this->native->activate($licenseCode));
    }

    public function refresh(): void
    {
        $this->check($this->native->refresh());
    }

    public function isValid(): bool
    {
        return $this->native->isValid();
    }

    public function getTier(): Tier
    {
        return Tier::fromCode($this->native->getTier());
    }

    public function hasFeature(string $featureKey): bool
    {
        return $this->native->hasFeature($featureKey);
    }

    public function syncJwks(): void
    {
        $this->check($this->native->syncJwks());
    }

    public function deactivate(): void
    {
        $this->check($this->native->deactivate());
    }

    private function check(int $code): void
    {
        if ($code === Status::Ok->value) {
            return;
        }
        $status = Status::tryFrom($code) ?? Status::InternalPanic;
        throw new FonitasException($status);
    }
}
