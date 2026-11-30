package fonitas

import "testing"

func TestStatusAndTierStrings(t *testing.T) {
	if ErrExpired.Error() != "fonitas: lease expired" {
		t.Fatalf("expired error = %q", ErrExpired.Error())
	}
	if TierUltra.String() != "ultra" {
		t.Fatalf("tier = %s", TierUltra.String())
	}
	if Tier(99).String() != "none" {
		t.Fatalf("unknown tier = %s", Tier(99).String())
	}
}

func TestFailClosedBeforeInit(t *testing.T) {
	defaultClient = nil
	if IsValid() {
		t.Fatal("IsValid before Init")
	}
	if HasFeature("ssh_sync") {
		t.Fatal("HasFeature before Init")
	}
	if GetTier() != TierNone {
		t.Fatalf("tier = %s", GetTier())
	}
	if err := Activate("FNT-TEST"); err != ErrStorage {
		t.Fatalf("Activate before Init = %v", err)
	}
}

func TestClientRejectsEmptySlug(t *testing.T) {
	client, err := New("", "")
	if err != ErrInvalidArg {
		t.Fatalf("New empty slug = %v, client=%v", err, client)
	}
}

func TestClientOfflineWithoutLease(t *testing.T) {
	client, err := New("fonitas_sdk_go_test", "")
	if err != nil {
		t.Fatalf("New: %v", err)
	}
	if client.AppSlug() != "fonitas_sdk_go_test" {
		t.Fatalf("slug = %q", client.AppSlug())
	}
	if client.IsValid() {
		t.Fatal("expected invalid lease")
	}
	if client.GetTier() != TierNone {
		t.Fatalf("tier = %s", client.GetTier())
	}
	if client.HasFeature("ssh_sync") {
		t.Fatal("expected feature denied")
	}
	if err := client.Activate(""); err != ErrInvalidArg {
		t.Fatalf("Activate empty = %v", err)
	}
	if err := client.Deactivate(); err != nil {
		t.Fatalf("Deactivate: %v", err)
	}

	if err := Init("fonitas_sdk_go_test", ""); err != nil {
		t.Fatalf("Init: %v", err)
	}
	if IsValid() || HasFeature("ssh_sync") || GetTier() != TierNone {
		t.Fatal("package client should be unlicensed")
	}
	if err := Deactivate(); err != nil {
		t.Fatalf("package Deactivate: %v", err)
	}
}
