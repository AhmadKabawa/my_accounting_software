# basic data

Reserved for the basic CAT-02 owner. Add implementation only in the owning prompt; shared contracts stay in `details/shared`.

## Quick-create field inventory

| Field | Owner | Lookup | Selection | Create data / decision |
|---|---|---|---|---|
| Brand | catalog/brands | brands | single | name + optional slug/code; enabled |
| Product type | catalog/product_types | productTypes | single | name + required valid code (generated fallback); enabled |
| Origin country | catalog/countries | countries | single | central geographic reference; Owner Route only |
| Categories | catalog/categories | categories | multiple | parent/child tree and hierarchy path; Owner Route only |
| Genders | catalog/genders | genders | multiple | controlled canonical values not yet approved; disabled pending decision |
