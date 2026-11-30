package fonitas

import "fmt"

// Status is a C-ABI status code returned by libfonitas_core.
type Status int32

const (
	StatusOK           Status = 0
	ErrInvalidArg      Status = -1
	ErrCryptoFail      Status = -2
	ErrExpired         Status = -3
	ErrClockRollback   Status = -4
	ErrMachineMismatch Status = -5
	ErrNetwork         Status = -6
	ErrStorage         Status = -7
	ErrInternalPanic   Status = -99
)

// Error implements the error interface. StatusOK is not returned as an error.
func (s Status) Error() string {
	switch s {
	case StatusOK:
		return "fonitas: ok"
	case ErrInvalidArg:
		return "fonitas: invalid argument"
	case ErrCryptoFail:
		return "fonitas: cryptographic verification failed"
	case ErrExpired:
		return "fonitas: lease expired"
	case ErrClockRollback:
		return "fonitas: clock rollback detected"
	case ErrMachineMismatch:
		return "fonitas: machine fingerprint mismatch"
	case ErrNetwork:
		return "fonitas: network error"
	case ErrStorage:
		return "fonitas: secure storage error"
	case ErrInternalPanic:
		return "fonitas: internal panic"
	default:
		return fmt.Sprintf("fonitas: status %d", int32(s))
	}
}

// Tier is the license tier reported by fonitas_get_tier.
type Tier int32

const (
	TierNone    Tier = 0
	TierLite    Tier = 1
	TierPro     Tier = 2
	TierPremium Tier = 3
	TierUltra   Tier = 4
)

func (t Tier) String() string {
	switch t {
	case TierNone:
		return "none"
	case TierLite:
		return "lite"
	case TierPro:
		return "pro"
	case TierPremium:
		return "premium"
	case TierUltra:
		return "ultra"
	default:
		return "none"
	}
}
