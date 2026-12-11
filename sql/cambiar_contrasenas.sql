ALTER USER 'admin_bd'@'localhost'   IDENTIFIED BY 'SoyElAdmin#XD2026'    ACCOUNT UNLOCK;
ALTER USER 'gerente1'@'localhost'   IDENTIFIED BY 'ElJefeDeJefes$777'    ACCOUNT UNLOCK;
ALTER USER 'taquilla1'@'localhost'  IDENTIFIED BY 'ChambeaNoLlores#2026' ACCOUNT UNLOCK;
ALTER USER 'logistica1'@'localhost' IDENTIFIED BY 'AhiVieneElCamion#88'  ACCOUNT UNLOCK;

SELECT user, host, account_locked, password_last_changed
  FROM mysql.user
 WHERE user IN ('admin_bd', 'gerente1', 'taquilla1', 'logistica1');
