# rewuu

A small Haskell client for the **Rewuu Feedback Forms** REST API.

`rewuu` provides typed request and response records plus URL builders for the
documented endpoints. It has no external dependencies and never embeds a
credential: pass your own `ApiKey` at runtime. Use it with any HTTP client.

- Website: <https://rewuu.com/>
- API guide: <https://rewuu.com/integrations/api>
- Privacy: <https://rewuu.com/privacy>
- Terms: <https://rewuu.com/terms>

## Install

From Hackage (after the first release is published):

```cabal
build-depends: base >= 4.14 && < 5, rewuu == 0.1.0.0
```

Or build from source:

```sh
cabal build
cabal sdist
```

## Endpoints

The client builds requests for:

| Endpoint | Helper |
| --- | --- |
| `GET https://rewuu.com/api/rest/v1/conversations` | `getConversations` |
| `GET https://rewuu.com/api/rest/v1/conversations/{id}` | `getConversation` |
| `GET https://rewuu.com/api/rest/v1/events` | `getEvents` |

## Usage

```haskell
{-# LANGUAGE OverloadedStrings #-}

import Rewuu

main :: IO ()
main = do
  let key = ApiKey "rw_..."  -- read from your environment, never commit it
      req = getConversations key [("limit", "25")]
  print (requestMethod req)
  print (requestUrl req)
  print (requestHeaders req)
```

`Request` is a plain record, so the HTTP client of your choice can consume
`requestMethod`, `requestUrl`, `requestHeaders` and `requestBody` directly.

The package also defines typed records for `Conversation`, `Event` and
`Collection a` responses returned by the API.

## Environment

The library does not read the environment itself. A common pattern is:

```haskell
import System.Environment (lookupEnv)

loadKey :: IO (Maybe ApiKey)
loadKey = fmap ApiKey <$> lookupEnv "REWUU_API_KEY"
```

## License

MIT — see [LICENSE](LICENSE).
