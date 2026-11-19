import CNDI
import Foundation

let code = pa_ndi_receiver_run(CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : nil)
exit(code)
