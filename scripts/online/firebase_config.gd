class_name FirebaseConfig
## Which Firebase project the game talks to. Copy these from the Firebase
## console: Project settings > General, and Authentication > Google > Web SDK.
## These are public identifiers, not secrets. The security rules
## (firebase/firestore.rules) are what protect the data.

static var project_id := "ramayan-journey"
static var api_key := "AIzaSyCmSqpljpRk8rOGugMoA3XWdwxAVvYsYH8"
static var web_client_id := "921331660654-3subgef6n37bsgeiembk379qv7cn79m0.apps.googleusercontent.com"

# Only the tests change these.
static var auth_url := "https://identitytoolkit.googleapis.com"
static var token_url := "https://securetoken.googleapis.com"
static var store_url := "https://firestore.googleapis.com"

static func is_ready() -> bool:
	return not project_id.is_empty() and not api_key.is_empty()
