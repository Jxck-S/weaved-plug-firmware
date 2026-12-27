# Commands the app can send to a plug

The app has 50 of these, plus `ping` and the pairing commands in [local-protocol.md](local-protocol.md). "Type" and "class" are packet fields 0 and 1. A dash means no value. None have been tried on a real BUZZI.

## Device (type 1, class 1)

| Command | Value |
|---|---|
| `get_dev_info` | - |
| `get_profile` | - |
| `set_profile` | `name`, `group`, `description`, `model`, `serial`, `customer`, `vendor`, `more` |
| `get_time` | - |
| `set_time` | `type`, `timestamp`, `timezone`, `identifier_code`, `daylight_saving`, `city_code` |
| `get_multi_cmd` | List of commands to run together |
| `set_multi_cmd` | Several settings together |
| `reboot` | - |
| `reset_default` | - |
| `check_firmware` | - |
| `upgrade_firmware` | `{"new_version":"…"}` |
| `test_cmd` | `{"item":"1"}` to `"5"`, from a factory test screen |
| `test_report` | - |

`check_firmware` returns `version`, and `new_version` if there is an update. The app also handles two messages from the plug: `new_firmware` and `fw_upgrade_result`.

## Users and pairing (type 1, class 3)

| Command | Value |
|---|---|
| `get_pin` | - |
| `set_pin` | `pin` |
| `list_user_detail` | - |
| `del_user` | `id` |
| `unbind` | `id` |
| `enable_proxy_bind` | `{"timer":"180"}` |
| `proxy_bind` | Built by the app |
| `get_neighbor` | - |

## Wi-Fi (type 1, class 8)

| Command | Value |
|---|---|
| `scan_wifi` | - |
| `scan_list` | - |
| `connect_wifi` | `{"wifi_ap":{"ssid","security","password","uid"}}` |
| `wifi_reset` | - |

## Switch (type 2)

| Class | Command | Value |
|---|---|---|
| 5 | `set_power` | `{"power":"on"}` or `"off"`, optionally `countdown` |
| 5 | `power` | `on` or `off`, plain text |
| 8 | `get_status` | - |

## Infrared (type 8, class 8)

| Command | Value |
|---|---|
| `key_code` | `key_code`, `type` |
| `key_learn` | `key`, `type` |

## Schedules (type 47, class 0)

| Command | Value |
|---|---|
| `get_schedule_list` | - |
| `get_schedule` | `id` |
| `add_schedule` | `name`, `enable`, `timezone`, start, stop and repeat times, `start_task`, `stop_task` |
| `edit_schedule` | The same, plus `id` and `revision` |
| `delete_schedule` | `{"id":["…"]}` |

## Tasks (type 49, class 0)

| Command | Value |
|---|---|
| `get_task_list` | - |
| `get_task` | `task_id` |
| `add_task` | `name`, `read_only`, `cmd_set` |

## Scenes, groups and simple schedules (type 53, class 0)

| Command | Value |
|---|---|
| `get_scene_list` | - |
| `get_scene_detail` | - |
| `add_scene` | `scene`, `task` |
| `set_scene_task` | `id`, `scene`, `task` |
| `exec_scene` | `scene` |
| `del_scene` | `scene` |
| `get_group_name` | - |
| `set_group_name` | `group` |
| `group_cmd` | `group`, `task_id` |
| `get_ezSchedule` | - |
| `set_ezSchedule` | `name`, `type`, `action`, `time`, `weekday` |
| `del_ezSchedule` | `name` |
