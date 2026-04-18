class Avo::Filters::ResolvedStatusFilter < Avo::Filters::BooleanFilter
  self.name = "Resolved status"

  def apply(request, query, values)
    resolved = values["resolved"]
    unresolved = values["unresolved"]

    # Nothing selected -> no filtering
    return query unless resolved || unresolved

    # Both selected -> no filtering (shows all)
    return query if resolved && unresolved

    return query.resolved if resolved
    return query.unresolved if unresolved

    query
  end

  def options
    {
      resolved: "Resolvido",
      unresolved: "Por resolver"
    }
  end
end
