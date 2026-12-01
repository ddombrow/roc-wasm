app [main!] { pf: platform "./platform/main.roc" }

import pf.Echo exposing [echo!]

main! = |_args| {
    echo!("Hello\n")
    Ok({})
}
