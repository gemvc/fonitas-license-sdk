#ifndef FONITAS_CORE_H
#define FONITAS_CORE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

int32_t fonitas_init(const char *app_slug, const char *storage_dir);
int32_t fonitas_activate(const char *license_code);
int32_t fonitas_refresh(void);
bool fonitas_is_valid(void);
int32_t fonitas_get_tier(void);
bool fonitas_has_feature(const char *feature_key);
int32_t fonitas_sync_jwks(void);
int32_t fonitas_deactivate(void);
void fonitas_free_string(char *ptr);

#ifdef __cplusplus
}
#endif

#endif /* FONITAS_CORE_H */
