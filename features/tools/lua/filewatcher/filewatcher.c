#include <lua.h>
#include <lauxlib.h>

#include <stddef.h>
#include <sys/inotify.h>
#include <unistd.h>

#include <errno.h>
#include <limits.h>
#include <string.h>

#define WATCHER_MT_NAME "inotify.watcher"

struct watcher {
    int fd;
    int wd;
    int mask;
};

static int l_watcher_wait(lua_State *L) {
    struct watcher *w = luaL_checkudata(L, 1, WATCHER_MT_NAME);
    int hasfilename = lua_isstring(L, 2);
    size_t fname_len;
    const char *filename = hasfilename ? lua_tolstring(L, 2, &fname_len) : "";
    int mask = 0;
    int parent_mask = w->mask;

    if (lua_istable(L, 3)) {
        size_t len = lua_rawlen(L, 3);
        for (size_t i = 1; i <= len; i++) {
            lua_rawgeti(L, 3, i);
            int m = (int)luaL_checkinteger(L, -1);
            if (!(parent_mask & m)) {
                return luaL_error(L, "asked to wait for event mask the watcher is not looking for!");
            }
            mask |= m;
            lua_pop(L, 1);
        }
    } else {
        mask = parent_mask;
    }

    char buf[sizeof(struct inotify_event) + NAME_MAX + 1];

    for (;;) {
        ssize_t n = read(w->fd, buf, sizeof(buf));

        if (n < 0) {
            if (errno == EINTR) continue;
            return luaL_error(L, "inotify read: %s", strerror(errno));
        }
        size_t offset = 0;
        while (offset < (size_t)n) {
            struct inotify_event *event = (struct inotify_event *)(buf + offset);

            if (event->mask & mask) {
                if (hasfilename) {
                    if (event->len > 0 && memcmp(event->name, filename, fname_len) == 0) {
                        lua_pushinteger(L, event->mask);
                        return 1;
                    }
                } else if (!hasfilename) {
                    lua_pushinteger(L, event->mask);
                    lua_pushlstring(L, event->name, event->len);
                    return 2;
                }
            }

            offset += sizeof(struct inotify_event) + event->len;
        }
    }
}

static int l_watcher_close(lua_State *L) {
    struct watcher *w = luaL_checkudata(L, 1, WATCHER_MT_NAME);
    if (w->fd != -1) {
        inotify_rm_watch(w->fd, w->wd);
        close(w->fd);
        w->fd = -1;
        w->wd = -1;
    }
    return 0;
}

static int l_watch(lua_State *L) {
    const char *directory = luaL_checkstring(L, 2);
    int mask = 0;
    if (lua_istable(L, 3)) {
        int len = lua_rawlen(L, 3);

        for (int i = 1; i <= len; i++) {
            lua_rawgeti(L, 3, i);
            mask |= (int)luaL_checkinteger(L, -1);
            lua_pop(L, 1);
        }
    } else {
        mask = IN_ALL_EVENTS;
    }

    int fd = inotify_init1(0);
    if (fd == -1) return luaL_error(L, "inotify_init1: %s", strerror(errno));

    int wd = inotify_add_watch(fd, directory, mask);
    if (wd == -1) {
        int err = errno;
        close(fd);
        return luaL_error(L, "inotify_add_watch(%s): %s", directory, strerror(err));
    }

    struct watcher *w = (struct watcher *)lua_newuserdata(L, sizeof(struct watcher));
    w->fd = fd;
    w->wd = wd;
    w->mask = mask;
    luaL_setmetatable(L, WATCHER_MT_NAME);
    return 1;
}

static void set_constant(lua_State *L, const char *name, int value) {
    lua_pushinteger(L, value);
    lua_setfield(L, -2, name);
}

int luaopen_filewatcher(lua_State *L) {
    // Create watcher metatable.
    luaL_newmetatable(L, WATCHER_MT_NAME);
    lua_pushcfunction(L, l_watcher_close);
    lua_setfield(L, -2, "__gc");
    lua_newtable(L);
    lua_pushcfunction(L, l_watcher_close);
    lua_setfield(L, -2, "close");
    lua_pushcfunction(L, l_watcher_wait);
    lua_setfield(L, -2, "wait");
    lua_setfield(L, -2, "__index");
    lua_pop(L, 1);

    lua_newtable(L);

    // library is a function, but I also wanted to output constants so we use __call
    // this is only ran 1 time so we don't need a named one for this.
    lua_newtable(L);
    lua_pushcfunction(L, l_watch);
    lua_setfield(L, -2, "__call");
    lua_setmetatable(L, -2);

    // all events from add watch.
    // IN_MOVE and IN_CLOSE are combined masks from the 2 above them
    // IN_ALL_EVENTS is obviously a combined mask for all events
    lua_newtable(L);
    set_constant(L, "IN_ACCESS", IN_ACCESS);
    set_constant(L, "IN_MODIFY", IN_MODIFY);
    set_constant(L, "IN_ATTRIB", IN_ATTRIB);
    set_constant(L, "IN_CLOSE_WRITE", IN_CLOSE_WRITE);
    set_constant(L, "IN_CLOSE_NOWRITE", IN_CLOSE_NOWRITE);
    set_constant(L, "IN_CLOSE", IN_CLOSE);
    set_constant(L, "IN_OPEN", IN_OPEN);
    set_constant(L, "IN_MOVED_FROM", IN_MOVED_FROM);
    set_constant(L, "IN_MOVED_TO", IN_MOVED_TO);
    set_constant(L, "IN_MOVE", IN_MOVE);
    set_constant(L, "IN_CREATE", IN_CREATE);
    set_constant(L, "IN_DELETE", IN_DELETE);
    set_constant(L, "IN_DELETE_SELF", IN_DELETE_SELF);
    set_constant(L, "IN_MOVE_SELF", IN_MOVE_SELF);
    set_constant(L, "IN_ALL_EVENTS", IN_ALL_EVENTS);
    lua_setfield(L, -2, "events");
    return 1;
}
