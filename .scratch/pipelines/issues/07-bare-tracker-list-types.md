# Types used by a bare `kastellan tracker list`

Type: grilling

## Question

`kastellan tracker list` returns the `listReady` set (planner pre-filtering
answer, item 3), but `listReady(types)` needs a type set and the CLI is called
bare by scaffolded upstream prompts. Which types does it use with no argument:
`task` only, or every key in `.sandcastle/pipelines.yaml` (keys-as-authority,
table-contract answer item 8; missing file means `task`)? Is there a flag to
narrow it, and how does that interact with the untyped-ticket default?
