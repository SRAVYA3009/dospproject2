import gleam/erlang/process

pub type Msg {
  SetNeighbors(List(process.Subject(Msg)))
  Start
  Gossip
  PushSum(Float, Float)
  PushSumConverged(Int)
  WhoAmI(Int)
  Terminated
}