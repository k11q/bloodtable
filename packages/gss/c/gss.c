#include <GSS/GSS.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    gss_name_t service;
    gss_ctx_id_t context;
    OM_uint32 major, minor;
} Login;

/// `name` is such as `postgres@db.example`.
void *blood_gss_open(const uint8_t *name, uint64_t len) {
    Login *l = calloc(1, sizeof *l);
    if (!l) return NULL;
    gss_buffer_desc text = {len, (void *)name};
    l->service = GSS_C_NO_NAME;
    l->context = GSS_C_NO_CONTEXT;
    l->major = gss_import_name(&l->minor, &text, GSS_C_NT_HOSTBASED_SERVICE, &l->service);
    return l;
}

/// Writes what to send next and returns its length, which can be 0. -1 if it does not work.
int64_t blood_gss_step(void *login, const uint8_t *token, uint64_t len, uint8_t *out, uint64_t room) {
    Login *l = login;
    if (GSS_ERROR(l->major)) return -1;
    gss_buffer_desc in = {len, (void *)token}, made = GSS_C_EMPTY_BUFFER;
    OM_uint32 minor;
    l->major = gss_init_sec_context(&l->minor, GSS_C_NO_CREDENTIAL, &l->context, l->service, GSS_KRB5_MECHANISM, GSS_C_MUTUAL_FLAG, 0,
                                    GSS_C_NO_CHANNEL_BINDINGS, len ? &in : GSS_C_NO_BUFFER, NULL, &made, NULL, NULL);
    int64_t size = GSS_ERROR(l->major) || made.length > room ? -1 : (int64_t)made.length;
    if (size > 0) memcpy(out, made.value, made.length);
    gss_release_buffer(&minor, &made);
    return size;
}

/// Whether both sides know who the other one is.
int32_t blood_gss_is_done(void *login) { return ((Login *)login)->major == GSS_S_COMPLETE; }

/// Writes why the last step did not work, and returns the length of that.
uint64_t blood_gss_why(void *login, uint8_t *out, uint64_t room) {
    Login *l = login;
    OM_uint32 minor, more = 0;
    gss_buffer_desc text = GSS_C_EMPTY_BUFFER;
    int own = l->minor != 0;
    if (GSS_ERROR(gss_display_status(&minor, own ? l->minor : l->major, own ? GSS_C_MECH_CODE : GSS_C_GSS_CODE, GSS_KRB5_MECHANISM, &more, &text))) return 0;
    uint64_t size = text.length < room ? text.length : room;
    memcpy(out, text.value, size);
    gss_release_buffer(&minor, &text);
    return size;
}

void blood_gss_close(void *login) {
    Login *l = login;
    OM_uint32 minor;
    if (l->context != GSS_C_NO_CONTEXT) gss_delete_sec_context(&minor, &l->context, GSS_C_NO_BUFFER);
    if (l->service != GSS_C_NO_NAME) gss_release_name(&minor, &l->service);
    free(l);
}
