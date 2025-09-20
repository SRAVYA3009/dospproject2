// Shared message types (simple tagged tuples)
pub type Msg {
  Gossip(String)
  //GossipHeard
  PushSum(Float, Float)
  Start
  Terminated
  WhoAmI(Int)
}
