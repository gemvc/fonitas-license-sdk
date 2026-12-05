package fonitas

/*
#cgo CFLAGS: -I${SRCDIR}/include
#cgo LDFLAGS: -lfonitas_core
#include "fonitas_core.h"
#include <stdlib.h>
*/
import "C"
import (
	"sync"
	"unsafe"
)

// Client is a thin wrapper around the process-wide libfonitas_core runtime.
// Entitlement decisions stay in the native library. A second New call replaces
// the native runtime for the whole process.
type Client struct {
	appSlug string
}

// New initializes the native runtime for appSlug.
// storageDir is forwarded to fonitas_init and is currently unused by the core.
func New(appSlug, storageDir string) (*Client, error) {
	if err := callInit(appSlug, storageDir); err != nil {
		return nil, err
	}
	return &Client{appSlug: appSlug}, nil
}

// AppSlug returns the slug passed to New.
func (c *Client) AppSlug() string {
	if c == nil {
		return ""
	}
	return c.appSlug
}

// Activate exchanges licenseCode for a signed certificate and stores it.
func (c *Client) Activate(licenseCode string) error {
	if c == nil {
		return ErrInvalidArg
	}
	return callActivate(licenseCode)
}

// Refresh renews the stored offline certificate with the Fonitas backend.
func (c *Client) Refresh() error {
	if c == nil {
		return ErrInvalidArg
	}
	return statusFrom(C.fonitas_refresh())
}

// IsValid reports whether the stored certificate passes offline verification.
// A missing client or any native failure is invalid.
func (c *Client) IsValid() bool {
	if c == nil {
		return false
	}
	return bool(C.fonitas_is_valid())
}

// GetTier returns the verified tier. Failures resolve to TierNone.
func (c *Client) GetTier() Tier {
	if c == nil {
		return TierNone
	}
	return Tier(C.fonitas_get_tier())
}

// HasFeature reports whether the verified certificate includes featureKey.
func (c *Client) HasFeature(featureKey string) bool {
	if c == nil {
		return false
	}
	cKey := C.CString(featureKey)
	defer C.free(unsafe.Pointer(cKey))
	return bool(C.fonitas_has_feature(cKey))
}

// SyncJWKS refreshes the JSON Web Key Set through the native core.
func (c *Client) SyncJWKS() error {
	if c == nil {
		return ErrInvalidArg
	}
	return statusFrom(C.fonitas_sync_jwks())
}

// Deactivate clears the stored certificate and notifies the backend.
func (c *Client) Deactivate() error {
	if c == nil {
		return ErrInvalidArg
	}
	return statusFrom(C.fonitas_deactivate())
}

var (
	defaultMu     sync.RWMutex
	defaultClient *Client
)

func getDefaultClient() *Client {
	defaultMu.RLock()
	defer defaultMu.RUnlock()
	return defaultClient
}

// Init initializes the package-level client. It matches the documented Go quick start.
func Init(appSlug, storageDir string) error {
	client, err := New(appSlug, storageDir)
	if err != nil {
		return err
	}
	defaultMu.Lock()
	defaultClient = client
	defaultMu.Unlock()
	return nil
}

// IsValid reports the package-level client's offline verification result.
func IsValid() bool {
	return getDefaultClient().IsValid()
}

// HasFeature reports whether the package-level certificate includes featureKey.
func HasFeature(featureKey string) bool {
	return getDefaultClient().HasFeature(featureKey)
}

// GetTier returns the package-level client's tier.
func GetTier() Tier {
	return getDefaultClient().GetTier()
}

// Activate activates a license on the package-level client.
func Activate(licenseCode string) error {
	c := getDefaultClient()
	if c == nil {
		return ErrStorage
	}
	return c.Activate(licenseCode)
}

// Refresh renews the package-level client's stored certificate.
func Refresh() error {
	c := getDefaultClient()
	if c == nil {
		return ErrStorage
	}
	return c.Refresh()
}

// SyncJWKS syncs JWKS on the package-level client.
func SyncJWKS() error {
	c := getDefaultClient()
	if c == nil {
		return ErrStorage
	}
	return c.SyncJWKS()
}

// Deactivate clears the package-level client's stored certificate.
func Deactivate() error {
	c := getDefaultClient()
	if c == nil {
		return ErrStorage
	}
	return c.Deactivate()
}

func callInit(appSlug, storageDir string) error {
	cSlug := C.CString(appSlug)
	defer C.free(unsafe.Pointer(cSlug))
	cDir := C.CString(storageDir)
	defer C.free(unsafe.Pointer(cDir))
	return statusFrom(C.fonitas_init(cSlug, cDir))
}

func callActivate(licenseCode string) error {
	cCode := C.CString(licenseCode)
	defer C.free(unsafe.Pointer(cCode))
	return statusFrom(C.fonitas_activate(cCode))
}

func statusFrom(code C.int32_t) error {
	if code == 0 {
		return nil
	}
	return Status(code)
}
