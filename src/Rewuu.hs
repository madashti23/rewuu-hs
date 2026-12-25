{-# LANGUAGE OverloadedStrings #-}

-- |
-- Module      : Rewuu
-- Description : Typed request helpers for the Rewuu Feedback Forms REST API.
--
-- The module builds requests for the endpoints documented at
-- <https://rewuu.com/integrations/api>. It has no external dependencies so it
-- can be used from any Haskell application that has an HTTP client.
--
-- All functions are pure: they build a 'Request' description that the caller
-- can hand to the HTTP client of their choice. No credentials are embedded in
-- the package; pass your own 'ApiKey' at runtime.
module Rewuu
  ( -- * Credentials
    ApiKey (..)
  , authorizationHeader
    -- * Requests
  , Method (..)
  , Endpoint (..)
  , Request (..)
  , renderMethod
  , renderEndpoint
  , buildUrl
  , request
  , getConversations
  , getConversation
  , getEvents
    -- * Responses
  , Conversation (..)
  , Event (..)
  , Collection (..)
  ) where

import Data.Char (isAlphaNum, ord)
import Data.List (intercalate)
import Numeric (showHex)

-- | An API key for the Rewuu Feedback Forms API.
newtype ApiKey = ApiKey String
  deriving (Eq, Show)

-- | HTTP methods used by the documented endpoints.
data Method
  = GET
  | POST
  | PATCH
  | DELETE
  deriving (Eq, Show)

-- | Documented REST endpoints below the API base URL.
data Endpoint
  = Conversations
  -- ^ @/conversations@
  | ConversationEndpoint String
  -- ^ @/conversations/{id}@
  | Events
  -- ^ @/events@
  deriving (Eq, Show)

-- | A request description that can be passed to any HTTP client.
data Request = Request
  { requestMethod :: Method
  , requestUrl :: String
  , requestHeaders :: [(String, String)]
  , requestBody :: Maybe String
  }
  deriving (Eq, Show)

-- | A feedback conversation returned by the API.
data Conversation = Conversation
  { conversationId :: String
  , conversationName :: Maybe String
  , conversationCreatedAt :: Maybe String
  }
  deriving (Eq, Show)

-- | An event returned by the API.
data Event = Event
  { eventId :: String
  , eventType :: String
  , eventConversationId :: Maybe String
  , eventCreatedAt :: Maybe String
  }
  deriving (Eq, Show)

-- | A list envelope used by collection responses.
newtype Collection a = Collection
  { collectionItems :: [a]
  }
  deriving (Eq, Show)

-- | Base URL of the Rewuu Feedback Forms REST API.
apiBase :: String
apiBase = "https://rewuu.com/api/rest/v1"

-- | Render an HTTP method as text.
renderMethod :: Method -> String
renderMethod GET = "GET"
renderMethod POST = "POST"
renderMethod PATCH = "PATCH"
renderMethod DELETE = "DELETE"

-- | Render an endpoint as a path below 'apiBase'.
renderEndpoint :: Endpoint -> String
renderEndpoint Conversations = "/conversations"
renderEndpoint (ConversationEndpoint conversationId) =
  "/conversations/" ++ urlEncode conversationId
renderEndpoint Events = "/events"

-- | Percent-encode a path segment or query value.
urlEncode :: String -> String
urlEncode = concatMap encodeChar
  where
    encodeChar c
      | isAlphaNum c || c `elem` ("-_.~" :: String) = [c]
      | otherwise =
          let hex = showHex (ord c) ""
           in '%' : replicate (2 - length hex) '0' ++ hex

-- | Build a full URL for an endpoint and optional query parameters.
buildUrl :: Endpoint -> [(String, String)] -> String
buildUrl endpoint params =
  let base = apiBase ++ renderEndpoint endpoint
      query =
        intercalate
          "&"
          [urlEncode key ++ "=" ++ urlEncode value | (key, value) <- params]
   in case query of
        "" -> base
        _ -> base ++ "?" ++ query

-- | Build an authorised request. Pass 'Nothing' for a request without a body.
request :: Method -> ApiKey -> Endpoint -> [(String, String)] -> Maybe String -> Request
request method key endpoint params body =
  Request
    { requestMethod = method
    , requestUrl = buildUrl endpoint params
    , requestHeaders =
        [ authorizationHeader key
        , ("Accept", "application/json")
        ]
          ++ maybe [] (const [("Content-Type", "application/json")]) body
    , requestBody = body
    }

-- | Build the @Authorization@ header for an API key.
authorizationHeader :: ApiKey -> (String, String)
authorizationHeader (ApiKey key) = ("Authorization", "Bearer " ++ key)

-- | List conversations. Supports query parameters such as @page@ and @limit@.
getConversations :: ApiKey -> [(String, String)] -> Request
getConversations key params = request GET key Conversations params Nothing

-- | Fetch one conversation by its identifier.
getConversation :: ApiKey -> String -> Request
getConversation key conversationId = request GET key (ConversationEndpoint conversationId) [] Nothing

-- | List events. Supports query parameters such as @conversation_id@.
getEvents :: ApiKey -> [(String, String)] -> Request
getEvents key params = request GET key Events params Nothing
