create or replace package consumo as

  procedure carga_ingresos(
    p_fecha_al date
  );

  function ultima_compra(
    p_articulo varchar2
  ) return date;

end consumo;
