# Cloud servers and endpoints

## Servers

| Server | Used for | DNS on 2026-12-27 |
|---|---|---|
| `https://api.blackloud.com` | Main API | Does not exist (NXDOMAIN) |
| `https://weather.blackloud.com` | Sunrise and sunset | Does not exist (NXDOMAIN) |
| `https://s5.securepilot.com` | Development API, and the library's default | Resolves; the domain may just be parked |
| `https://weather.securepilot.com` | Development weather | Resolves; same addresses |
| `http://www.blackloud.com` | Help, manual, privacy and shop pages | Resolves, behind Cloudflare |
| MQTT broker | Remote control | Address is given out by the API, so unknown |

`blackloud.com` is still registered to someone, so do not assume its subdomains will stay dead. **Never put a stock plug on the internet for testing.**

## Signing and certificates

- Most calls send `api_key`, `time` and `api_token`. In the Java code, `api_token = SHA1(api_secret + time)`.
- After login, calls also send the session `token`.
- User login uses HTTP digest. Device login has both a digest and a client-certificate version.
- **`libbee.so` turns certificate checking off.** Every function that creates an HTTP request also calls `khttp_ssl_skip_auth`, which leads to `SSL_CTX_set_verify(ctx, 0, NULL)`.
- **The Java calls do check certificates.** They use the normal Android and OkHttp clients.

## Called from Java

All are `POST` with form fields.

| Endpoint | Fields | Purpose |
|---|---|---|
| `/v1/user/registration` | `type`, `cc`, `mobile_number`, `pw`, `vd_code`, `email`, `username`, `reg_service`, `genCert` | Create an account |
| `/v1/user/check_identifier` | `identifier`, `get_id`, signing | Check whether an account exists |
| `/v1/user/request_email_validation` | `email`, signing | Resend the validation email |
| `/v1/user/request_pwd_reset` | `username`, `email` | Reset a password |
| `/v1/user/get_info` | `token` | Account details |
| `/v1/user/get_device_list` | `token`, signing | List plugs |
| `/v1/user/add_device` | `token`, `device_id`, `pin`, `level`, `pinCheck`, `req_key`, `device_info`, signing | Add a plug |
| `/v1/user/edit_device` | `token`, `device_id`, `device_info`, signing | Rename or edit a plug |
| `/v1/user/rm_device` | `token`, `device_id`, signing | Remove a plug |
| `/cs/v1/module_cloud/register_user` | JSON: `type`, `pw`, `email`, `username`, `access_key` | Register through a partner cloud |
| `/v1/get_sunforecast` (weather server) | `token`, `zipcode` | Sunrise and sunset |

"Signing" means `api_key`, `api_token` and `time`. `add_device` exists twice in the app, so not every field is sent each time.

## In the native library

These are all the URL paths in `libbee.so`. It is a general Gemtek library also meant for cameras and other products, so **being listed does not mean the BUZZI uses it**. HTTP methods were not checked.

### User

| Endpoint | Fields |
|---|---|
| `/v1/user/login?device_id=…&app_identifier=…` | HTTP digest, `tz` |
| `/social/v1/login/{provider}` | JSON: `api_key`, `api_token`, `time`, `identifier`, `name`, `about`, `device_id`, `app_identifier`, and optionally `msg_srv`, `mid`, `tz`, `lang` |
| `/v1/user/registration` | `type=EMAIL`, `reg_service`, `username`, `email`, `pw`, `send_mail` |
| `/v1/user/add_device` | `token`, signing, `device_id`, `pin`, `req_key` |
| `/v1/user/get_device_list` | `token`, signing |
| `/v1/user/rm_device` | `token`, signing, `device_id` |
| `/v1/user/get_service_all` | `token`, `api_key` |
| `/v1/user/get_service_info` | `token`, `api_key`, `service` |
| `/v1/user/ios/logout` | `token`, signing, `mid` |
| `/app_get_srv?id=…` | Short version of the service list |

### Device: what a plug would call

| Endpoint | Fields |
|---|---|
| `/v3/device/registration` | `mac`, `productname`, `vendor_cert`, `recovery` |
| `/v1/device/activation` | `device_id` |
| `/v1/device/login` | HTTP digest or client certificate, `tz` |
| `/v1/device/get_service_all` | `token`, `api_key` |
| `/v1/device/get_service_info` | `token`, `api_key`, `service` |
| `/v1/device/edit_info` | `token`, `device_info` |
| `/v1/device/get_user_list` | `token`, `api_key`, optionally `api_token`, `time` |
| `/v1/device/add_user` | `token`, signing, `user_id` |
| `/v1/device/rm_user` | `token`, signing, `user_id` |
| `/v1/device/reset_default` | `token`, signing |
| `/v1/device/data_upload` | `token`, `report`, `data`, signing |
| `/v1/device/upload_device_list/` | `token`, signing, `vendor`, `device_list` |

### Device management

`/dm/v2/info` reports the installed `version`, so it is worth watching for during an update check. That link is **inferred**.

| Endpoint | Fields |
|---|---|
| `/dm/v2/info` | `gid`, `mac`, `type`, `model_name`, `version`, `project_name`, optionally `content` |
| `/dm/v1/event` | `local`, `remote`, `tz`, `timestamp`, `event`, `text`, `version` |
| `/mgr/v1/client_data` | JSON: `project_id`, `cloudId`, `data`, signing |
| `/cs/v1/get_cloud_info` | `mac`, signing |

### Messages and notifications

| Endpoint | Fields |
|---|---|
| `/mec_msg/v1/send` | `token`, signing, `qos`, `type`, `expire`, `dst`, `text` |
| `/mec_msg/v1/get` | `token`, signing, `serial` |
| `/mec_msg/v1/batch_send_same_msg` | JSON: `token`, `api_key`, `qos`, `type`, `expire`, `dsts`, `text` |
| `/notify/v1/send` | JSON: `token`, `api_key`, `dsts`, `text` |
| `/mail/v1/send` | signing, `identifier`, `subject`, `email_content`, `device_info` |

### Probably for other products

| Endpoint | Fields |
|---|---|
| `/cvr/v2/upload_event` | `device_id`, `type`, `time`, `description` |
| `/rma/v1/mac_modify` | `old_mac`, `new_mac`, signing |
| `/rma/v1/get_mac_modify` | `token`, signing |
| `/sigmu/v1/device_cardinfo/` | `mac`, `card_id`, `index`, signing |
| `/sigmu/v1/device_cardinfo?mac=…` | signing |

**No firmware download address appears anywhere in the app.**

## Other sites the app contacts

| Address | Purpose |
|---|---|
| `http://www.ntp.org/` | Checks whether the internet works |
| `https://maps.googleapis.com/maps/api/geocode/xml` | Turns the phone's location into a zip code |
| Google Analytics, Google Tag Manager, Crashlytics | Usage and crash reports, from bundled libraries |
| `https://www.amazon.com/dp/B06XK2XPPJ` | Link to the Alexa skill |
