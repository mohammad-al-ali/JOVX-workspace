# JOVX Performance Edge Versions

- admin-console v4 — `d192c55ffa09146b54f3cd0c1cbb6afa0ba9d490ef72425aa9b77bc7532a48e1`
- admin-grocery-orders v4 — `6dfeac2773a45c7adcb4091b0d39c771c71976d159426e8ca68a23cfcb6ead23`
- admin-delivery-ops v8 — `9077ec6e7af4f695822a45be8043863e6386f8c7a0797ea50f5564d2f60c27cd`
- member-home-bootstrap v3 — `8dcd187e0210692c1eea03689b6235d9c0489f9da332e6635d06a59dfd9bd72b`
- courier-delivery v9 — `0e9fddf52ed6a80fd5b04f59004c6b74acd2aa798beaf85e60ce80f820af7ab6`

Compatibility rule: optimized modes are opt-in (`lite=1`, `compact=1`, `mode=live`, `mode=active`). Requests from older clients without those flags keep the previous full behavior.
