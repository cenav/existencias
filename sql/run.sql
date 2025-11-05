declare
  l_rep existencias.t_reporte;
begin
  l_rep := existencias.anticuamiento(2025, 8, 12, '03');
end;