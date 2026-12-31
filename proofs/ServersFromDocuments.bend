# proofs of laws/ServersFromDocuments.bend
import Base
import ../src/openapi.bend as Openapi
import ../src/server.bend as Server
import ../laws/ServersFromDocuments.bend as Laws

def Laws.document_server(_doc, _instructions):
  {==}

def Laws.tools_count(ops):
  match ops:
    case []:
      {==}
    case _one <> rest:
      %Laws.tools_count(rest) : {1n+List.length(&2, Server.ToolSpec,
        Openapi.tools(rest)) == 1n+_ : Nat}
      {==}

def Laws.tools_each(_op, _rest):
  {==}
