(defun c:runplot ( / blkname doc blks blkdef file f line data
                           frameW frameH ptlist str x y txtobj pline )
  (vl-load-com)
  (setq doc (vla-get-ActiveDocument (vlax-get-acad-object)))
  (setq blks (vla-get-Blocks doc))

  ;; Выбор вхождения блока в чертеже
  (setq ent (entsel "\nУкажите блок: "))
  (if (not ent)
    (progn (princ "\nНичего не выбрано.") (exit))
  )
  (setq obj (vlax-ename->vla-object (car ent)))
  (if (not (= (vla-get-ObjectName obj) "AcDbBlockReference"))
    (progn (princ "\nЭто не вхождение блока!") (exit))
  )
  ;; Получаем эффективное имя блока (учитываем динамические блоки)
  (if (vlax-property-available-p obj 'EffectiveName)
    (setq blkname (vla-get-EffectiveName obj))
    (setq blkname (vla-get-Name obj))
  )

  ;; Ищем файл данных (лежит рядом с DWG, можно изменить путь)
  (setq file (strcat (getvar "dwgprefix") blkname ".dat"))
  (if (not (findfile file))
    (progn (princ (strcat "\nФайл " file " не найден!")) (exit))
  )

  (setq f (open file "r"))
  (setq frameW nil frameH nil ptlist nil)

  ;; Парсим строки
  (while (setq line (read-line f))
    (setq data (read (strcat "(" line ")")))  ; строка -> список
    (cond
      ((= (car data) 'FRAME)
       (setq frameW (atof (rtos (cadr data) 2 8))
             frameH (atof (rtos (caddr data) 2 8)))
      )
      ((= (car data) 'CONTACT)
       (setq str (vl-princ-to-string (cadr data))
             x   (atof (rtos (caddr data) 2 8))
             y   (atof (rtos (cadddr data) 2 8)))
       (setq ptlist (cons (list str x y) ptlist))
      )
    )
  )
  (close f)
  (setq ptlist (reverse ptlist))

  ;; Объект определения блока
  (setq blkdef (vla-Item blks blkname))

  ;; Убедимся, что слой "defpoints" существует
  (if (not (tblsearch "layer" "defpoints"))
    (vla-Add (vla-get-Layers doc) "defpoints")
  )

  ;; Рамка – прямоугольник от (0,0) до (frameW, frameH)
  (if (and frameW frameH)
    (progn
      ;; Четыре отрезка (линии)
      (foreach line-pts
        (list
		  (list (list 0.0 0.0 0.0) (list frameW 0.0 0.0))
		  (list (list frameW 0.0 0.0) (list frameW frameH 0.0))
		  (list (list frameW frameH 0.0) (list 0.0 frameH 0.0))
		  (list (list 0.0 frameH 0.0) (list 0.0 0.0 0.0))
        )
        (setq line-obj (vla-AddLine blkdef
                   (vlax-3D-point (car line-pts))
                   (vlax-3D-point (cadr line-pts))))
        (vla-put-Layer line-obj "defpoints")
      )
    )
  )

  ;; Подписи контактов
  (foreach item ptlist
    (setq str (car item)
          x   (cadr item)
          y   (caddr item))
    (setq txtobj (vla-AddText blkdef
                   str
                   (vlax-3D-point x y 0.0)
                   3  ;; высота текста – подберите нужную
                 ))
    (vla-put-Layer txtobj "defpoints")
    ;; При необходимости добавьте стиль, выравнивание:
    (vla-put-Alignment txtobj acAlignmentMiddleCenter)
    (vla-put-TextAlignmentPoint txtobj (vlax-3D-point x y 0.0))
  )

  (vla-Regen doc acAllViewports)
  (princ (strcat "\nВ блок \"" blkname "\" добавлены рамка и " (itoa (length ptlist)) " подписей."))
  (princ)
)