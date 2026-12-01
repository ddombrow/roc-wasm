platform ""
    requires {} { main! : () => {} }
    exposes [Stdout]
    packages {}
    provides { "roc_main": main_for_host! }
    hosted {
        "roc_stdout_line": Stdout.line!,
    }
    targets: {
        inputs_dir: "targets/",
        wasm32: {
            inputs: ["host.wasm", app],
            exports: ["wasm_main"],
        },
    }

import Stdout

main_for_host! : () => {}
main_for_host! = main!
