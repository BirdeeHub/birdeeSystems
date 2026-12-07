
```lua
local watch_dir = require("filewatcher")
local watch_events = { watch_dir.events.IN_CLOSE_WRITE, watch_dir.events.IN_MODIFY }
-- make sure the directory exists or it will error
local watcher = watch_dir("/tmp/somedir", watch_events)
while true do
    -- watcher can only wait on events provided to watch_dir
    local ok, event_number = pcall(function()
        return watcher:wait(watcher, "myfilename", watch_events)
    end)
    if not ok then
        break
    end
    if event_number == watch_dir.events.IN_CLOSE_WRITE then
        -- do something on this event
    elseif event_number == watch_dir.events.IN_MODIFY then
        -- do something on this event
    end
end
```
